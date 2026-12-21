import 'package:flutter/services.dart';

/// Thin bridge to the first-party Android adapters in `MainActivity`.
///
/// Only capabilities that no maintained Flutter plugin satisfies live here: the
/// sticky phone battery temperature broadcast, the connected-device foreground
/// service and the user-enabled floating monitor overlay. Every call degrades to
/// a safe no-op when the channel is absent, so tests and other platforms run
/// without a device.
class PlatformBridge {
  const PlatformBridge({MethodChannel channel = const MethodChannel(channelName)})
      : _channel = channel;

  static const String channelName = 'com.horizontalzzz.jexfyz/platform';

  final MethodChannel _channel;

  Future<String?> phoneBatteryTemperatureC() async {
    try {
      return await _channel.invokeMethod<String>('phoneBatteryTemperatureC');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<bool> canDrawOverlays() async {
    try {
      return await _channel.invokeMethod<bool>('canDrawOverlays') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> requestOverlayPermission() async {
    try {
      await _channel.invokeMethod<void>('requestOverlayPermission');
    } on MissingPluginException {
      // No overlay support on this platform.
    } on PlatformException {
      // The owner declined or the platform rejected the request.
    }
  }

  Future<void> startForeground(String text) => _invoke('startForeground', text);

  Future<void> updateForeground(String text) => _invoke('updateForeground', text);

  Future<void> stopForeground() => _invoke('stopForeground', '');

  /// Throws [PlatformException] with `OVERLAY_DENIED` when the owner has not
  /// granted display-over-other-apps.
  Future<void> startOverlay(String text) => _invoke('startOverlay', text);

  Future<void> updateOverlay(String text) => _invoke('updateOverlay', text);

  Future<void> stopOverlay() => _invoke('stopOverlay', '');

  Future<void> _invoke(String method, String text) async {
    try {
      await _channel.invokeMethod<void>(method, {'text': text});
    } on MissingPluginException {
      // No platform adapter on this platform.
    }
  }
}
