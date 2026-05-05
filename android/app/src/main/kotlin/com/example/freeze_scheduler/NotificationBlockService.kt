package com.example.freeze_scheduler

import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.BroadcastReceiver
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

class NotificationBlockService : NotificationListenerService() {

    private val receiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action == "com.example.freeze_scheduler.SNOOZE_EXISTING") {
                snoozeAllActive()
            }
        }
    }

    override fun onCreate() {
        super.onCreate()
        val filter = IntentFilter("com.example.freeze_scheduler.SNOOZE_EXISTING")
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(receiver, filter)
        }
    }

    override fun onDestroy() {
        unregisterReceiver(receiver)
        super.onDestroy()
    }

    private fun snoozeAllActive() {
        val remainingMs = getFocusModeRemainingMs()
        if (remainingMs <= 0L) return

        val prefs = getSharedPreferences("freeze_scheduler_prefs", Context.MODE_PRIVATE)
        val blockedPackages = prefs.getStringSet("blocked_packages", emptySet()) ?: emptySet()

        activeNotifications?.forEach { sbn ->
            if (blockedPackages.contains(sbn.packageName)) {
                if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                    snoozeNotification(sbn.key, remainingMs)
                } else {
                    cancelNotification(sbn.key)
                }
            }
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return
        val packageName = sbn.packageName ?: return

        val prefs = getSharedPreferences("freeze_scheduler_prefs", Context.MODE_PRIVATE)
        val blockedPackages = prefs.getStringSet("blocked_packages", emptySet()) ?: emptySet()

        val remainingMs = getFocusModeRemainingMs()
        if (remainingMs <= 0L) return

        if (blockedPackages.contains(packageName)) {
            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                snoozeNotification(sbn.key, remainingMs)
            } else {
                cancelNotification(sbn.key)
            }
        }
    }

    private fun getFocusModeRemainingMs(): Long {
        val prefs = getSharedPreferences("freeze_scheduler_prefs", Context.MODE_PRIVATE)
        val jsonStr = prefs.getString("schedules_json", "[]") ?: "[]"
        try {
            val array = org.json.JSONArray(jsonStr)
            if (array.length() == 0) return 0L

            val calendar = java.util.Calendar.getInstance()
            val androidDay = calendar.get(java.util.Calendar.DAY_OF_WEEK)
            val currentDay = if (androidDay == java.util.Calendar.SUNDAY) 7 else androidDay - 1
            
            val nowHour = calendar.get(java.util.Calendar.HOUR_OF_DAY)
            val nowMinute = calendar.get(java.util.Calendar.MINUTE)
            val nowMinutes = nowHour * 60 + nowMinute
            
            var maxRemaining = 0L

            for (i in 0 until array.length()) {
                val obj = array.getJSONObject(i)
                val isEnabled = obj.optBoolean("isEnabled", true)
                if (!isEnabled) continue
                
                val daysArray = obj.getJSONArray("daysOfWeek")
                var dayMatch = false
                for (j in 0 until daysArray.length()) {
                    if (daysArray.getInt(j) == currentDay) {
                        dayMatch = true
                        break
                    }
                }
                if (!dayMatch) continue
                
                val startMinutes = obj.getInt("startHour") * 60 + obj.getInt("startMinute")
                val endMinutes = obj.getInt("endHour") * 60 + obj.getInt("endMinute")
                
                val active = if (startMinutes <= endMinutes) {
                    nowMinutes in startMinutes until endMinutes
                } else {
                    nowMinutes >= startMinutes || nowMinutes < endMinutes
                }
                
                if (active) {
                    var diffMins = endMinutes - nowMinutes
                    if (diffMins <= 0) diffMins += 24 * 60
                    val ms = diffMins * 60L * 1000L
                    if (ms > maxRemaining) maxRemaining = ms
                }
            }
            return maxRemaining
        } catch (e: Exception) {
            e.printStackTrace()
        }
        return 0L
    }
}
