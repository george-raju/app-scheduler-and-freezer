package com.example.freeze_scheduler

import android.app.Activity
import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.KeyEvent
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.EditText
import android.widget.TextView

/**
 * Two-mode full-screen PIN gate:
 *
 *  MODE_DEACTIVATE_ADMIN  (default) — Step 1
 *    Shown when someone tries to deactivate the Device Admin.
 *    ✔ Correct PIN → removes Device Admin, sets DEACT_PENDING flag,
 *      keeps PIN in prefs (so Step 2 can still enforce it), goes Home.
 *    ✘ Wrong PIN    → error shown, stays open.
 *    ✕ Cancel       → goes Home (admin stays active).
 *
 *  MODE_CONFIRM_UNINSTALL — Step 2
 *    Shown by AppBlockService when the package installer appears for
 *    Freeze Scheduler AND the DEACT_PENDING flag is set.
 *    ✔ Correct PIN → clears PIN, clears DEACT_PENDING flag,
 *      finishes (installer comes back into focus and proceeds).
 *    ✘ Wrong PIN    → error shown, stays open.
 *    ✕ Cancel       → goes Home (uninstall blocked).
 */
class PinGateActivity : Activity() {

    companion object {
        const val MODE_DEACTIVATE_ADMIN   = "deactivate_admin"
        const val MODE_CONFIRM_UNINSTALL  = "confirm_uninstall"
        const val EXTRA_MODE              = "gate_mode"

        // Flag stored in native prefs indicating Step-1 completed legitimately
        const val PREFS_NATIVE      = "freeze_scheduler_prefs"
        const val KEY_DEACT_PENDING = "deact_pending"
        const val KEY_DEACT_TIME    = "deact_pending_time"
        private const val PENDING_TIMEOUT_MS = 5 * 60 * 1000L  // 5 minutes
    }

    private val enteredPin = StringBuilder()
    private lateinit var dots: List<View>
    private lateinit var errorText: TextView
    private lateinit var gateTitle: TextView
    private lateinit var gateSubtitle: TextView
    private lateinit var gateEmoji: TextView

    private lateinit var mode: String

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // Float above lock screen and system dialogs
        window.addFlags(
            WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
            WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD or
            WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
            WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
        )

        setContentView(R.layout.activity_pin_gate)

        mode = intent.getStringExtra(EXTRA_MODE) ?: MODE_DEACTIVATE_ADMIN

        gateEmoji    = findViewById(R.id.gateEmoji)
        gateTitle    = findViewById(R.id.gateTitle)
        gateSubtitle = findViewById(R.id.gateSubtitle)
        errorText    = findViewById(R.id.errorText)

        dots = listOf(
            findViewById(R.id.dot1),
            findViewById(R.id.dot2),
            findViewById(R.id.dot3),
            findViewById(R.id.dot4)
        )

        applyModeUi()
        wireNumberPad()
    }

    // ── UI configuration per mode ────────────────────────────────────────────

    private fun applyModeUi() {
        when (mode) {
            MODE_DEACTIVATE_ADMIN -> {
                gateEmoji.text    = "🛡️"
                gateTitle.text    = "Uninstall Protection"
                gateSubtitle.text = "Step 1 of 2 — Enter your 4-digit PIN\nto remove Device Admin rights."
            }
            MODE_CONFIRM_UNINSTALL -> {
                gateEmoji.text    = "⚠️"
                gateTitle.text    = "Confirm Uninstall"
                gateSubtitle.text = "Step 2 of 2 — Enter PIN again\nto confirm app uninstallation."
                gateTitle.setTextColor(0xFFFF6B6B.toInt())
            }
        }
    }

    // ── Number pad wiring ────────────────────────────────────────────────────

    private fun wireNumberPad() {
        val numButtons = mapOf(
            R.id.btn0 to '0', R.id.btn1 to '1', R.id.btn2 to '2',
            R.id.btn3 to '3', R.id.btn4 to '4', R.id.btn5 to '5',
            R.id.btn6 to '6', R.id.btn7 to '7', R.id.btn8 to '8',
            R.id.btn9 to '9'
        )
        for ((id, digit) in numButtons) {
            findViewById<Button>(id).setOnClickListener { appendDigit(digit) }
        }
        findViewById<Button>(R.id.btnDel).setOnClickListener { deleteDigit() }
        findViewById<Button>(R.id.btnCancel).setOnClickListener { goHome() }
    }

    private fun appendDigit(digit: Char) {
        if (enteredPin.length >= 4) return
        enteredPin.append(digit)
        updateDots()
        errorText.text = ""
        // Auto-submit when 4 digits are entered
        if (enteredPin.length == 4) {
            Handler(Looper.getMainLooper()).postDelayed({ verifyPin() }, 120)
        }
    }

    private fun deleteDigit() {
        if (enteredPin.isNotEmpty()) {
            enteredPin.deleteCharAt(enteredPin.length - 1)
            updateDots()
        }
    }

    private fun updateDots() {
        val filled = 0xFF6C63FF.toInt()
        val empty  = 0xFF2A2A40.toInt()
        dots.forEachIndexed { i, dot ->
            val drawable = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(if (i < enteredPin.length) filled else empty)
            }
            dot.background = drawable
        }
    }

    // ── PIN verification ─────────────────────────────────────────────────────

    private fun verifyPin() {
        val entered    = enteredPin.toString()
        val correctPin = getStoredPin()

        if (correctPin.isEmpty()) {
            // No PIN configured — deactivate freely (should not normally happen)
            handleCorrectPin()
            return
        }

        if (entered == correctPin) {
            handleCorrectPin()
        } else {
            errorText.text = "❌ Incorrect PIN. Try again."
            enteredPin.clear()
            updateDots()
        }
    }

    private fun handleCorrectPin() {
        when (mode) {

            MODE_DEACTIVATE_ADMIN -> {
                // Step 1: Remove Device Admin but KEEP the PIN so Step 2 still enforces it.
                // Set a flag so AppBlockService knows Step 1 is done and will show Step 2.
                setDeactivationPending(true)
                removeAdmin()
                android.widget.Toast.makeText(
                    this,
                    "✅ Step 1 done. Device Admin removed.\n" +
                    "You must enter the PIN once more in the uninstall screen.",
                    android.widget.Toast.LENGTH_LONG
                ).show()
                goHome()  // Go Home — installer will appear when user taps Uninstall again
            }

            MODE_CONFIRM_UNINSTALL -> {
                // Step 2: User confirmed uninstall — clear the PIN and flag, let installer proceed.
                clearPin()
                setDeactivationPending(false)
                android.widget.Toast.makeText(
                    this,
                    "✅ PIN accepted. Freeze Scheduler can now be uninstalled.",
                    android.widget.Toast.LENGTH_LONG
                ).show()
                finish()  // Return to installer — PIN is now gone, AppBlockService won't block
            }
        }
    }

    // ── Key handling ─────────────────────────────────────────────────────────

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        return when (keyCode) {
            KeyEvent.KEYCODE_BACK        -> { goHome(); true }
            KeyEvent.KEYCODE_APP_SWITCH  -> true  // block recents
            KeyEvent.KEYCODE_HOME        -> { goHome(); true }
            else                         -> super.onKeyDown(keyCode, event)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() { goHome() }

    // If the activity is paused (swiped away, etc.) and PIN is still set → go Home
    override fun onPause() {
        super.onPause()
        if (!isFinishing && getStoredPin().isNotEmpty()) {
            goHome()
        }
    }

    // ── Helpers ──────────────────────────────────────────────────────────────

    private fun goHome() {
        startActivity(
            android.content.Intent(android.content.Intent.ACTION_MAIN).apply {
                addCategory(android.content.Intent.CATEGORY_HOME)
                addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
            }
        )
        finish()
    }

    private fun getStoredPin(): String {
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        return prefs.getString("flutter.uninstall_pin", "") ?: ""
    }

    private fun clearPin() {
        val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        prefs.edit().putString("flutter.uninstall_pin", "").apply()
    }

    private fun setDeactivationPending(pending: Boolean) {
        val prefs = getSharedPreferences(PREFS_NATIVE, Context.MODE_PRIVATE)
        prefs.edit()
            .putBoolean(KEY_DEACT_PENDING, pending)
            .putLong(KEY_DEACT_TIME, if (pending) System.currentTimeMillis() else 0L)
            .apply()
    }

    private fun removeAdmin() {
        try {
            val dpm   = getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
            val admin = ComponentName(this, FreezeDeviceAdminReceiver::class.java)
            if (dpm.isAdminActive(admin)) dpm.removeActiveAdmin(admin)
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }
}
