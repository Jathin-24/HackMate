package com.example.hackmate
import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
 private val channelName = "app.hackmate/share"
 private var channel: MethodChannel? = null
 override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
  super.configureFlutterEngine(flutterEngine)
  channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
  channel?.setMethodCallHandler { call, result -> if (call.method == "getInitialShare") { result.success(sharedText(intent)) } else result.notImplemented() }
 }
 override fun onCreate(savedInstanceState: Bundle?) { super.onCreate(savedInstanceState) }
 override fun onNewIntent(intent: Intent) { super.onNewIntent(intent); setIntent(intent); channel?.invokeMethod("onShare", sharedText(intent)) }
 private fun sharedText(intent: Intent?): String? {
  if (intent?.action != Intent.ACTION_SEND && intent?.action != Intent.ACTION_SEND_MULTIPLE) return null
  val single = intent.getStringExtra(Intent.EXTRA_TEXT) ?: intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString()
  if (!single.isNullOrBlank()) return single
  if (intent.action == Intent.ACTION_SEND_MULTIPLE) {
   val values = intent.getCharSequenceArrayListExtra(Intent.EXTRA_TEXT)
   if (!values.isNullOrEmpty()) return values.joinToString("\n")
  }
  return null
 }
}
