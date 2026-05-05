package com.example.freeze_scheduler

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityServiceInfo
import android.app.admin.DevicePolicyManager
import android.app.ActivityManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo

class AppBlockService : AccessibilityService() {

    companion object {
        private val SETTINGS_PACKAGES = setOf(
            "com.android.settings",
            "com.samsung.android.settings",
            "com.miui.securitycenter",
            "com.huawei.systemmanager",
            "com.oneplus.settings",
            "com.oppo.settings",
            "com.vivo.settings"
        )
        private val INSTALLER_PACKAGES = setOf(
            "com.android.packageinstaller",
            "com.google.android.packageinstaller",
            "com.samsung.android.packageinstaller",
            "com.miui.packageinstaller"
        )
        // Keywords that ONLY appear on the DEACTIVATION screen, NOT on the activation screen
        private val DEACTIVATE_ONLY_KEYWORDS = listOf(
            "deactivate", "remove admin", "disable admin"
        )
        private const val PENDING_TIMEOUT_MS = 5 * 60 * 1000L
    }

    private val handler = Handler(Looper.getMainLooper())
    private val periodicChecker = object : Runnable {
        override fun run() {
            if (isFocusModeOn()) {
                val blockedPackages = getBlockedPackages()
                if (blockedPackages.isNotEmpty()) {
                    val am = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
                    for (pkg in blockedPackages) {
                        try {
                            am.killBackgroundProcesses(pkg)
                        } catch (e: Exception) {
                            // Ignored
                        }
                    }

                    // Forcefully check if the currently active window is a blocked app
                    val root = rootInActiveWindow
                    if (root != null && root.packageName != null) {
                        val activePkg = root.packageName.toString()
                        if (blockedPackages.contains(activePkg) && 
                            activePkg != "com.example.freeze_scheduler" && 
                            activePkg != "com.android.systemui" && 
                            activePkg != "com.android.launcher3") {
                            
                            performGlobalAction(GLOBAL_ACTION_HOME)
                            
                            val flutterPrefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                            val count = flutterPrefs.getLong("flutter.stat_$activePkg", 0L)
                            flutterPrefs.edit().putLong("flutter.stat_$activePkg", count + 1).apply()
                            
                            showToast("Focus mode started. App closed automatically.")
                            showBlockNotification(activePkg)
                        }
                    }
                }
            }
            handler.postDelayed(this, 5000) // Check every 5 seconds
        }
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        val dataDirPath = applicationInfo.dataDir
        val userId = android.os.Process.myUid() / 100000
        if (userId == 999 || dataDirPath.contains("999") ||
            !dataDirPath.contains("com.example.freeze_scheduler")) {
            disableSelf(); return
        }
        val info = AccessibilityServiceInfo().apply {
            eventTypes = (AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED
                    or AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED
                    or AccessibilityEvent.TYPE_VIEW_CLICKED)
            feedbackType = AccessibilityServiceInfo.FEEDBACK_GENERIC
            flags = (AccessibilityServiceInfo.FLAG_INCLUDE_NOT_IMPORTANT_VIEWS
                    or AccessibilityServiceInfo.FLAG_RETRIEVE_INTERACTIVE_WINDOWS)
            notificationTimeout = 0
        }
        serviceInfo = info
        
        // Start proactive background clearer
        handler.post(periodicChecker)
    }

    override fun onUnbind(intent: Intent?): Boolean {
        handler.removeCallbacks(periodicChecker)
        return super.onUnbind(intent)
    }

    override fun onDestroy() {
        handler.removeCallbacks(periodicChecker)
        super.onDestroy()
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        val packageName = event.packageName?.toString() ?: return
        if (packageName == "com.example.freeze_scheduler") return
        if (packageName == "com.android.systemui") return

        val uninstallPin = getUninstallPin()

        // ══════════════════════════════════════════════════════════════════
        //  UNINSTALL / DEACTIVATION PROTECTION
        // ══════════════════════════════════════════════════════════════════
        if (uninstallPin.isNotEmpty()) {

            // ── SKIP if the user is in the middle of ACTIVATING device admin ──
            // (Activation screen also contains "Freeze Scheduler" + "device administrator",
            //  which would otherwise be misdetected as a deactivation attempt.)
            if (isActivationInProgress()) return

            val isSettings  = SETTINGS_PACKAGES.contains(packageName)
            val isInstaller = INSTALLER_PACKAGES.contains(packageName)

            if (isSettings) {
                when (event.eventType) {

                    // ── "Deactivate" BUTTON CLICK ────────────────────────────
                    AccessibilityEvent.TYPE_VIEW_CLICKED -> {
                        val txt = extractEventText(event)
                        if (isStrictDeactivateText(txt)) {
                            performGlobalAction(GLOBAL_ACTION_BACK)
                            launchPinGate(PinGateActivity.MODE_DEACTIVATE_ADMIN)
                            return
                        }
                    }

                    // ── Settings window appears ──────────────────────────────
                    AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED,
                    AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED -> {
                        val root = rootInActiveWindow ?: return
                        val allText = getAllNodeText(root)

                        val hasFreezeScheduler = allText.any {
                            it.contains("Freeze Scheduler", ignoreCase = true)
                        }
                        if (!hasFreezeScheduler) return

                        // Case A: Deactivation screen (has "Deactivate" button/text)
                        val hasDeactivate = allText.any { isStrictDeactivateText(it) }
                        if (hasDeactivate) {
                            performGlobalAction(GLOBAL_ACTION_BACK)
                            launchPinGate(PinGateActivity.MODE_DEACTIVATE_ADMIN)
                            return
                        }

                        // Case B: App Info page (has "Uninstall" button) — show PIN immediately
                        val hasUninstall = allText.any {
                            it.contains("Uninstall", ignoreCase = true)
                        }
                        if (hasUninstall) {
                            if (isDeviceAdminActive()) {
                                // Admin still active — Step 1 PIN required
                                launchPinGate(PinGateActivity.MODE_DEACTIVATE_ADMIN)
                            } else if (isDeactivationPendingAndRecent()) {
                                // Admin removed (Step 1 done) — Step 2 PIN required
                                launchPinGate(PinGateActivity.MODE_CONFIRM_UNINSTALL)
                            } else {
                                // No permission — block completely
                                performGlobalAction(GLOBAL_ACTION_HOME)
                                showToast("🔒 Uninstall blocked. Remove the PIN in Freeze Scheduler first.")
                            }
                            return
                        }
                    }
                }
            }

            // ── Package installer appears for our app ────────────────────────
            if (isInstaller &&
                (event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED ||
                 event.eventType == AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED)) {

                val root = rootInActiveWindow
                val nodes = root?.findAccessibilityNodeInfosByText("Freeze Scheduler")
                if (!nodes.isNullOrEmpty()) {
                    if (isDeactivationPendingAndRecent()) {
                        // Step 1 was done — show Step 2 confirmation
                        launchPinGate(PinGateActivity.MODE_CONFIRM_UNINSTALL)
                    } else {
                        // Bypass attempt — go Home
                        performGlobalAction(GLOBAL_ACTION_HOME)
                        showToast("🔒 Cannot uninstall. Enter PIN inside Freeze Scheduler first.")
                    }
                    return
                }
            }
        }

        // ══════════════════════════════════════════════════════════════════
        //  FOCUS MODE APP BLOCKING
        // ══════════════════════════════════════════════════════════════════
        if (event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED &&
            event.eventType != AccessibilityEvent.TYPE_VIEW_CLICKED) return
        if (packageName == "com.android.launcher3") return
        if (packageName == "com.google.android.apps.nexuslauncher") return
        if (!isFocusModeOn()) return

        val blockedPackages = getBlockedPackages()
        if (blockedPackages.contains(packageName)) {
            performGlobalAction(GLOBAL_ACTION_HOME)
            val flutterPrefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val count = flutterPrefs.getLong("flutter.stat_$packageName", 0L)
            flutterPrefs.edit().putLong("flutter.stat_$packageName", count + 1).apply()
            showToast("Focus Mode blocked this app")
            showBlockNotification(packageName)
        }
    }

    override fun onInterrupt() { /* required */ }

    // ── Detection helpers ────────────────────────────────────────────────────

    /**
     * Returns true ONLY for deactivation keywords — NOT "device administrator"
     * (which also appears on the activation screen).
     */
    private fun isStrictDeactivateText(text: String): Boolean {
        val lower = text.lowercase()
        return DEACTIVATE_ONLY_KEYWORDS.any { lower.contains(it) }
    }

    private fun getAllNodeText(node: AccessibilityNodeInfo): List<String> {
        val result = mutableListOf<String>()
        node.text?.toString()?.takeIf { it.isNotBlank() }?.let { result.add(it) }
        node.contentDescription?.toString()?.takeIf { it.isNotBlank() }?.let { result.add(it) }
        for (i in 0 until node.childCount) {
            val child = node.getChild(i) ?: continue
            result.addAll(getAllNodeText(child))
            child.recycle()
        }
        return result
    }

    private fun extractEventText(event: AccessibilityEvent): String {
        val sb = StringBuilder()
        event.text?.forEach { sb.append(it).append(" ") }
        event.contentDescription?.let { sb.append(it) }
        return sb.toString().trim()
    }

    /** True while the user is on the Device Admin ACTIVATION screen (not deactivation) */
    private fun isActivationInProgress(): Boolean {
        val prefs = getSharedPreferences("freeze_scheduler_prefs", Context.MODE_PRIVATE)
        val until = prefs.getLong("activation_in_progress_until", 0L)
        return System.currentTimeMillis() < until
    }

    /** True if Freeze Scheduler is currently an active Device Admin */
    private fun isDeviceAdminActive(): Boolean {
        return try {
            val dpm   = getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
            val admin = ComponentName(this, FreezeDeviceAdminReceiver::class.java)
            dpm.isAdminActive(admin)
        } catch (_: Exception) { false }
    }

    /** True if Step 1 (Device Admin removal via PIN) was done recently */
    private fun isDeactivationPendingAndRecent(): Boolean {
        val prefs = getSharedPreferences(PinGateActivity.PREFS_NATIVE, Context.MODE_PRIVATE)
        val pending = prefs.getBoolean(PinGateActivity.KEY_DEACT_PENDING, false)
        val time    = prefs.getLong(PinGateActivity.KEY_DEACT_TIME, 0L)
        if (!pending) return false
        return (System.currentTimeMillis() - time) < PENDING_TIMEOUT_MS
    }

    // ── Launch / utility ─────────────────────────────────────────────────────

    private fun launchPinGate(mode: String) {
        val intent = Intent(this, PinGateActivity::class.java).apply {
            putExtra(PinGateActivity.EXTRA_MODE, mode)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or
                     Intent.FLAG_ACTIVITY_CLEAR_TOP or
                     Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        startActivity(intent)
    }

    private fun showToast(msg: String) =
        android.widget.Toast.makeText(this, msg, android.widget.Toast.LENGTH_LONG).show()

    private fun showBlockNotification(packageName: String) {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as android.app.NotificationManager
        val channelId = "freeze_block_alerts"
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
            if (nm.getNotificationChannel(channelId) == null) {
                nm.createNotificationChannel(android.app.NotificationChannel(
                    channelId, "Focus Mode Alerts",
                    android.app.NotificationManager.IMPORTANCE_HIGH))
            }
        }
        val b = if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O)
            android.app.Notification.Builder(this, channelId)
        else android.app.Notification.Builder(this)
        b.setContentTitle("$packageName Blocked")
            .setContentText("This app is currently in focus mode.")
            .setSmallIcon(android.R.drawable.ic_lock_lock)
            .setAutoCancel(true)
        nm.notify(packageName.hashCode(), b.build())
    }

    private fun getUninstallPin(): String {
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        return prefs.getString("flutter.uninstall_pin", "") ?: ""
    }

    private fun getBlockedPackages(): Set<String> {
        val prefs = getSharedPreferences("freeze_scheduler_prefs", Context.MODE_PRIVATE)
        return prefs.getStringSet("blocked_packages", emptySet()) ?: emptySet()
    }

    private fun isFocusModeOn(): Boolean {
        val prefs = getSharedPreferences("freeze_scheduler_prefs", Context.MODE_PRIVATE)
        val jsonStr = prefs.getString("schedules_json", "[]") ?: "[]"
        try {
            val array = org.json.JSONArray(jsonStr)
            if (array.length() == 0) return false
            val cal = java.util.Calendar.getInstance()
            val androidDay = cal.get(java.util.Calendar.DAY_OF_WEEK)
            val currentDay = if (androidDay == java.util.Calendar.SUNDAY) 7 else androidDay - 1
            val nowMinutes = cal.get(java.util.Calendar.HOUR_OF_DAY) * 60 +
                             cal.get(java.util.Calendar.MINUTE)
            for (i in 0 until array.length()) {
                val obj = array.getJSONObject(i)
                if (!obj.optBoolean("isEnabled", true)) continue
                val daysArray = obj.getJSONArray("daysOfWeek")
                var dayMatch = false
                for (j in 0 until daysArray.length()) {
                    if (daysArray.getInt(j) == currentDay) { dayMatch = true; break }
                }
                if (!dayMatch) continue
                val startMin = obj.getInt("startHour") * 60 + obj.getInt("startMinute")
                val endMin   = obj.getInt("endHour")   * 60 + obj.getInt("endMinute")
                val active = if (startMin <= endMin)
                    nowMinutes in startMin until endMin
                else nowMinutes >= startMin || nowMinutes < endMin
                if (active) return true
            }
        } catch (e: Exception) { e.printStackTrace() }
        return false
    }
}
