package com.example.freeze_scheduler

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.widget.Button
import android.widget.TextView

class BlockActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_block)

        val blockedPackage = intent.getStringExtra("blocked_package") ?: ""
        
        // Increment usage stat in Flutter's shared preferences
        if (blockedPackage.isNotEmpty()) {
            val prefs = getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val currentCount = prefs.getLong("flutter.stat_$blockedPackage", 0L)
            prefs.edit().putLong("flutter.stat_$blockedPackage", currentCount + 1).apply()
        }

        val messageText = findViewById<TextView>(R.id.blockMessage)
        messageText.text = "This app is currently blocked.\nStay focused! 🔒"

        val packageText = findViewById<TextView>(R.id.blockedAppName)
        packageText.text = blockedPackage

        val goHomeBtn = findViewById<Button>(R.id.goHomeButton)
        goHomeBtn.setOnClickListener {
            goHome()
        }
    }

    override fun onBackPressed() {
        super.onBackPressed()
        goHome()
    }

    private fun goHome() {
        val homeIntent = Intent(Intent.ACTION_MAIN).apply {
            addCategory(Intent.CATEGORY_HOME)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        startActivity(homeIntent)
        finish()
    }
}
