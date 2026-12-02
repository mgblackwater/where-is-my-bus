package com.whereismybus.where_is_my_bus

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        ShortcutsChannel.register(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
    }
}
