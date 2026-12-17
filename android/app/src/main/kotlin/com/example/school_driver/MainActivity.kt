package com.example.school_driver

import android.content.Context
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/**
 * Shows the shared engine of [SchoolDriverApplication]. Closing or swiping
 * the activity away detaches it from the engine but never destroys the
 * engine, so a running trip keeps reporting its position.
 */
class MainActivity : FlutterActivity() {
    override fun provideFlutterEngine(context: Context): FlutterEngine =
        SchoolDriverApplication.from(context).engine()

    override fun shouldDestroyEngineWithHost(): Boolean = false
}
