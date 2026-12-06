package com.arpitpandey.mascott

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class FocusActionReceiver : BroadcastReceiver() {

    companion object {
        const val ACTION_PAUSE = "com.arpitpandey.mascott.ACTION_PAUSE"
        const val ACTION_RESUME = "com.arpitpandey.mascott.ACTION_RESUME"
        const val ACTION_FINISH = "com.arpitpandey.mascott.ACTION_FINISH"

        var onAction: ((String) -> Unit)? = null
    }

    override fun onReceive(context: Context?, intent: Intent?) {
        val action = intent?.action ?: return
        onAction?.invoke(action)
    }
}
