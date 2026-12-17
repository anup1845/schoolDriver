package com.example.school_driver

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.SystemClock
import android.util.Log

/**
 * Brings the trip GPS back when Android killed the app mid-trip.
 *
 * While a trip runs (Dart calls `setTripActive(true)`):
 * - a watchdog alarm fires every ~15 minutes;
 * - boot and app-update broadcasts are acted on.
 * Each one wakes [SchoolDriverApplication], whose Dart startup resumes the
 * saved trip (or, if Dart is still running, checks it is tracked). When the
 * trip ends everything is switched off again.
 *
 * Nothing can survive "Force stop" in the system settings: Android cancels
 * the alarms and blocks broadcasts until the app is opened again.
 */
object TrackingKeepAlive {
    private const val TAG = "TrackingKeepAlive"
    private const val PREFS = "tracking_keep_alive"
    private const val KEY_ACTIVE = "trip_active"
    private const val ACTION_WATCHDOG = "com.example.school_driver.TRACKING_WATCHDOG"
    private const val WATCHDOG_INTERVAL = AlarmManager.INTERVAL_FIFTEEN_MINUTES

    fun setTripActive(context: Context, active: Boolean) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit().putBoolean(KEY_ACTIVE, active).apply()
        if (active) scheduleWatchdog(context) else cancelWatchdog(context)
    }

    fun isTripActive(context: Context): Boolean =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getBoolean(KEY_ACTIVE, false)

    fun scheduleWatchdog(context: Context) {
        val alarms = context.getSystemService(AlarmManager::class.java) ?: return
        alarms.setInexactRepeating(
            AlarmManager.ELAPSED_REALTIME_WAKEUP,
            SystemClock.elapsedRealtime() + WATCHDOG_INTERVAL,
            WATCHDOG_INTERVAL,
            watchdogIntent(context),
        )
    }

    private fun cancelWatchdog(context: Context) {
        context.getSystemService(AlarmManager::class.java)?.cancel(watchdogIntent(context))
    }

    private fun watchdogIntent(context: Context): PendingIntent = PendingIntent.getBroadcast(
        context,
        0,
        Intent(context, TrackingWakeReceiver::class.java).setAction(ACTION_WATCHDOG),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    internal fun onWake(context: Context, action: String?) {
        if (!isTripActive(context)) {
            cancelWatchdog(context) // left over from an older trip
            return
        }
        Log.i(TAG, "Trip running, waking the app ($action)")
        // Alarms do not survive a reboot or an update: set it again.
        scheduleWatchdog(context)
        SchoolDriverApplication.from(context).wakeForTrip()
    }
}

/** Boot, app update and watchdog alarm: see [TrackingKeepAlive]. */
class TrackingWakeReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            "com.example.school_driver.TRACKING_WATCHDOG",
            -> TrackingKeepAlive.onWake(context, intent.action)
        }
    }
}
