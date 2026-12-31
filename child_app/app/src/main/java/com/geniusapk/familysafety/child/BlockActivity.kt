package com.geniusapk.familysafety.child

import android.app.Activity
import android.os.Bundle
import android.view.Gravity
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView

/** Friendly block screen shown when a parent-set limit is reached. */
class BlockActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val layout = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(64, 64, 64, 64)
        }

        val title = TextView(this).apply {
            text = "Time to take a break"
            textSize = 24f
            gravity = Gravity.CENTER
        }
        val message = TextView(this).apply {
            text = "Aaj ke liye is app ka time khatam ho gaya hai.\n" +
                "Your parent-set limit for this app is complete for today."
            textSize = 16f
            gravity = Gravity.CENTER
            setPadding(0, 32, 0, 32)
        }
        val homeButton = Button(this).apply {
            text = "Go to Home Screen"
            setOnClickListener {
                val home = android.content.Intent(android.content.Intent.ACTION_MAIN).apply {
                    addCategory(android.content.Intent.CATEGORY_HOME)
                    flags = android.content.Intent.FLAG_ACTIVITY_NEW_TASK
                }
                startActivity(home)
                finish()
            }
        }

        layout.addView(title)
        layout.addView(message)
        layout.addView(homeButton)
        setContentView(layout)
    }

    companion object {
        const val EXTRA_PACKAGE_NAME = "extra_package_name"
    }
}
