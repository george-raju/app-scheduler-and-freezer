package com.example.freeze_scheduler

import android.app.admin.DeviceAdminReceiver
import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.widget.Toast

class FreezeDeviceAdminReceiver : DeviceAdminReceiver() {

    override fun onEnabled(context: Context, intent: Intent) {
        Toast.makeText(
            context,
            "🛡️ Freeze Scheduler: Uninstall protection is now ACTIVE.",
            Toast.LENGTH_SHORT
        ).show()
    }

    /**
     * Called BEFORE Android shows the "Deactivate device administrator?" dialog.
     * We immediately launch PinGateActivity in MODE_DEACTIVATE_ADMIN (Step 1 of 2)
     * and schedule a second launch 400 ms later to cover the system confirmation dialog.
     */
    override fun onDisableRequested(context: Context, intent: Intent): CharSequence {
        val pin = getPin(context)

        val gateIntent = makePinGateIntent(context, PinGateActivity.MODE_DEACTIVATE_ADMIN)
        context.startActivity(gateIntent)

        // Re-launch to cover the system dialog that appears on top
        Handler(Looper.getMainLooper()).postDelayed({
            try { context.startActivity(gateIntent) } catch (_: Exception) {}
        }, 400)

        return if (pin.isNotEmpty()) {
            "⛔ A 4-digit PIN is required (Step 1 of 2). " +
            "Complete the PIN screen that just opened."
        } else {
            "Please confirm deactivation in the screen that just opened."
        }
    }

    /**
     * Called when Device Admin is actually removed.
     *
     * If DEACT_PENDING flag is set → Step 1 completed legitimately via PinGateActivity.
     *   PIN is still in prefs; AppBlockService will enforce Step 2.
     *
     * If DEACT_PENDING flag is NOT set → Bypass detected!
     *   Re-activate Device Admin and show an alert.
     */
    override fun onDisabled(context: Context, intent: Intent) {
        val prefs = context.getSharedPreferences(
            PinGateActivity.PREFS_NATIVE, Context.MODE_PRIVATE)
        val pending = prefs.getBoolean(PinGateActivity.KEY_DEACT_PENDING, false)
        val time    = prefs.getLong(PinGateActivity.KEY_DEACT_TIME, 0L)
        val recent  = (System.currentTimeMillis() - time) < 10_000L  // within 10 seconds

        if (pending && recent) {
            // Legitimate Step-1 deactivation — PIN still in prefs, Step 2 will handle it
            Toast.makeText(
                context,
                "Step 1 complete. Enter PIN once more in the uninstall screen.",
                Toast.LENGTH_LONG
            ).show()
        } else {
            // Bypass attempt — try to re-register as Device Admin immediately
            Toast.makeText(
                context,
                "⚠️ Security violation detected! Re-activating protection…",
                Toast.LENGTH_LONG
            ).show()

            Handler(Looper.getMainLooper()).postDelayed({
                try {
                    val adminComponent = ComponentName(context, FreezeDeviceAdminReceiver::class.java)
                    val reEnrollIntent = Intent(DevicePolicyManager.ACTION_ADD_DEVICE_ADMIN).apply {
                        putExtra(DevicePolicyManager.EXTRA_DEVICE_ADMIN, adminComponent)
                        putExtra(
                            DevicePolicyManager.EXTRA_ADD_EXPLANATION,
                            "Freeze Scheduler requires Device Admin rights to enforce parental controls."
                        )
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    context.startActivity(reEnrollIntent)
                } catch (e: Exception) { e.printStackTrace() }
            }, 600)
        }
    }

    // ── Helpers ──────────────────────────────────────────────────────────────

    private fun getPin(context: Context): String {
        val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        return prefs.getString("flutter.uninstall_pin", "") ?: ""
    }

    private fun makePinGateIntent(context: Context, mode: String): Intent =
        Intent(context, PinGateActivity::class.java).apply {
            putExtra(PinGateActivity.EXTRA_MODE, mode)
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
            )
        }
}
