import 'dart:async';
import 'package:flutter/services.dart';

/// Android ACTION_SEND bridge. iOS sharing intentionally requires a native
/// Share Extension and is not advertised as supported by this service.
class ShareIntentService {
  ShareIntentService._();
  static final instance = ShareIntentService._();
  static const _channel = MethodChannel('app.hackmate/share');
  final _controller = StreamController<String>.broadcast();
  Stream<String> get stream => _controller.stream;
  bool _initialized = false;
  String? _pending;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onShare' && call.arguments is String) {
        final value = (call.arguments as String).trim();
        if (value.isNotEmpty) _emit(value);
      }
    });
    try {
      final initial = await _channel.invokeMethod<String>('getInitialShare');
      if (initial != null && initial.trim().isNotEmpty) _emit(initial.trim());
    } on PlatformException {
      // The user can still add an event manually if the native bridge fails.
    } on MissingPluginException {
      // Web/iOS builds do not provide the Android share channel.
    }
  }

  void _emit(String value) { if (_controller.hasListener) { _controller.add(value); } else { _pending = value; } }
  String? takePending() { final value = _pending; _pending = null; return value; }
}
