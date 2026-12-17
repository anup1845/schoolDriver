package com.example.school_driver

import android.content.Context
import io.flutter.FlutterInjector
import io.flutter.app.FlutterApplication
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel

/**
 * Owns the app's single Flutter engine, so the Dart code (and with it the
 * trip GPS) outlives the screen.
 *
 * By default FlutterActivity creates its own engine and destroys it with
 * the activity: swiping the app away from Recents stopped the trip GPS.
 * Here the engine belongs to the process instead. The activity attaches to
 * it and leaves it running when it is destroyed. The GPS foreground service
 * keeps the process alive meanwhile.
 *
 * The engine is also started without any activity when the system wakes
 * the app for a running trip (boot, app update, watchdog alarm, see
 * [TrackingKeepAlive]); Dart then resumes the saved trip on its own.
 */
class SchoolDriverApplication : FlutterApplication() {

    private var channel: MethodChannel? = null

    /** The shared engine, created and started on first use. */
    @Synchronized
    fun engine(): FlutterEngine {
        FlutterEngineCache.getInstance().get(ENGINE_ID)?.let { return it }

        val engine = FlutterEngine(this) // registers all plugins
        channel = MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler { call, result ->
                when (call.method) {
                    "setTripActive" -> {
                        TrackingKeepAlive.setTripActive(this, call.arguments == true)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
        val loader = FlutterInjector.instance().flutterLoader()
        loader.startInitialization(this)
        loader.ensureInitializationComplete(this, null)
        engine.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint.createDefault()
        )
        FlutterEngineCache.getInstance().put(ENGINE_ID, engine)
        return engine
    }

    /**
     * Wakes the app for a running trip: starts the engine if needed (its
     * startup resumes the trip) or asks the running Dart code to check.
     */
    @Synchronized
    fun wakeForTrip() {
        if (FlutterEngineCache.getInstance().contains(ENGINE_ID)) {
            channel?.invokeMethod("resumeTracking", null)
        } else {
            engine()
        }
    }

    companion object {
        const val ENGINE_ID = "main"
        const val CHANNEL = "school_driver/background"

        fun from(context: Context) = context.applicationContext as SchoolDriverApplication
    }
}
