package com.example.freeze_scheduler

import android.accessibilityservice.AccessibilityServiceInfo
import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.provider.Settings
import android.view.accessibility.AccessibilityManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.freeze_scheduler/blocking"

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        
        // Anti-Clone Check: Prevent dual-apps and parallel space
        val dataDirPath = applicationInfo.dataDir
        val userId = android.os.Process.myUid() / 100000
        
        if (userId == 999 || 
            dataDirPath.contains("999") || 
            !dataDirPath.contains("com.example.freeze_scheduler") || 
            dataDirPath.contains("com.lbe.parallel") || 
            dataDirPath.contains("com.excelliance")) {
            
            android.widget.Toast.makeText(this, "Security Violation: Running Freeze Scheduler in a cloned/dual environment is prohibited.", android.widget.Toast.LENGTH_LONG).show()
            finish()
            kotlin.system.exitProcess(0)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "updateBlockedApps" -> {
                        val packages = call.argument<List<String>>("packages") ?: emptyList()
                        val prefs = getSharedPreferences("freeze_scheduler_prefs", Context.MODE_PRIVATE)
                        prefs.edit()
                            .putStringSet("blocked_packages", packages.toSet())
                            .apply()
                        result.success(true)
                    }
                    "updateSchedules" -> {
                        val json = call.argument<String>("json") ?: "[]"
                        val prefs = getSharedPreferences("freeze_scheduler_prefs", Context.MODE_PRIVATE)
                        prefs.edit()
                            .putString("schedules_json", json)
                            .apply()
                        result.success(true)
                    }
                    "snoozeExisting" -> {
                        val broadcastIntent = Intent("com.example.freeze_scheduler.SNOOZE_EXISTING")
                        sendBroadcast(broadcastIntent)
                        result.success(true)
                    }
                    "isAccessibilityEnabled" -> {
                        result.success(isAccessibilityServiceEnabled())
                    }
                    "isNotificationListenerEnabled" -> {
                        val enabledListeners = Settings.Secure.getString(contentResolver, "enabled_notification_listeners")
                        val enabled = enabledListeners?.contains(packageName) == true
                        result.success(enabled)
                    }
                    "openAccessibilitySettings" -> {
                        val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(true)
                    }
                    "openNotificationSettings" -> {
                        val intent = Intent("android.settings.ACTION_NOTIFICATION_LISTENER_SETTINGS")
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(true)
                    }
                    "getWeeklyUsage" -> {
                        val passedStartTime = call.argument<Long>("startTime") ?: call.argument<Int>("startTime")?.toLong()
                        val usageStatsManager = getSystemService(Context.USAGE_STATS_SERVICE) as android.app.usage.UsageStatsManager
                        val cal = java.util.Calendar.getInstance()
                        val endTime = cal.timeInMillis
                        
                        val startTime = passedStartTime ?: run {
                            cal.add(java.util.Calendar.DAY_OF_YEAR, -7)
                            cal.timeInMillis
                        }
                        
                        val queryUsageStats = usageStatsManager.queryUsageStats(
                            android.app.usage.UsageStatsManager.INTERVAL_BEST,
                            startTime,
                            endTime
                        )
                        
                        val usageMap = mutableMapOf<String, Long>()
                        if (queryUsageStats != null) {
                            for (stats in queryUsageStats) {
                                val timeInForeground = stats.totalTimeInForeground
                                if (timeInForeground > 0) {
                                    val current = usageMap[stats.packageName] ?: 0L
                                    usageMap[stats.packageName] = current + timeInForeground
                                }
                            }
                        }
                        result.success(usageMap)
                    }
                    "openUsageSettings" -> {
                        val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(true)
                    }
                    "isDeviceAdminActive" -> {
                        val dpm = getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
                        val adminComponent = ComponentName(this, FreezeDeviceAdminReceiver::class.java)
                        result.success(dpm.isAdminActive(adminComponent))
                    }
                    "activateDeviceAdmin" -> {
                        // Set flag so AppBlockService doesn't intercept the activation screen
                        getSharedPreferences("freeze_scheduler_prefs", Context.MODE_PRIVATE)
                            .edit()
                            .putLong("activation_in_progress_until", System.currentTimeMillis() + 60_000L)
                            .apply()

                        val adminComponent = ComponentName(this, FreezeDeviceAdminReceiver::class.java)
                        val intent = Intent(DevicePolicyManager.ACTION_ADD_DEVICE_ADMIN)
                        intent.putExtra(DevicePolicyManager.EXTRA_DEVICE_ADMIN, adminComponent)
                        intent.putExtra(
                            DevicePolicyManager.EXTRA_ADD_EXPLANATION,
                            "Required to prevent Freeze Scheduler from being uninstalled without a PIN."
                        )
                        startActivity(intent)
                        result.success(true)
                    }
                    "deactivateDeviceAdmin" -> {
                        // Clear activation flag
                        getSharedPreferences("freeze_scheduler_prefs", Context.MODE_PRIVATE)
                            .edit()
                            .putLong("activation_in_progress_until", 0L)
                            .apply()
                        val dpm = getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
                        val adminComponent = ComponentName(this, FreezeDeviceAdminReceiver::class.java)
                        dpm.removeActiveAdmin(adminComponent)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun isAccessibilityServiceEnabled(): Boolean {
        val am = getSystemService(Context.ACCESSIBILITY_SERVICE) as AccessibilityManager
        val enabledServices = am.getEnabledAccessibilityServiceList(
            AccessibilityServiceInfo.FEEDBACK_GENERIC
        )
        for (service in enabledServices) {
            if (service.resolveInfo.serviceInfo.packageName == packageName) {
                return true
            }
        }
        return false
    }
}
