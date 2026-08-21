package com.example.setu

import com.example.setu.asr.OnnxAsrPlugin
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Registered by hand rather than through the generated registrant: the
        // ASR bridge lives in the app module, not in a pub package.
        flutterEngine.plugins.add(OnnxAsrPlugin())
    }
}
