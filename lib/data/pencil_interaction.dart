import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Receives Apple Pencil interactions from the iOS host app.
///
/// UIKit delivers Apple Pencil double-taps through `UIPencilInteraction`.
/// [PencilInteractionPlugin] forwards them over a method channel, which this
/// class exposes as a broadcast stream.
class PencilInteraction {
  new _();

  static const _channel = MethodChannel(
    'com.adilhanney.saber/pencil_interaction',
  );

  static final _doubleTapController = StreamController<void>.broadcast();
  static var _initialized = false;

  /// Emits whenever the user double-taps the side of an Apple Pencil.
  static Stream<void> get onDoubleTap => _doubleTapController.stream;

  /// Registers the method channel handler.
  ///
  /// The handler is registered on all platforms so widget tests can simulate
  /// the native event; only iOS sends events in production.
  static void init() {
    if (_initialized) return;
    _initialized = true;

    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onPencilDoubleTap') {
        _doubleTapController.add(null);
      }
      return null;
    });
  }

  /// Simulates an Apple Pencil double-tap in widget tests.
  @visibleForTesting
  static void handleDoubleTapForTesting() => _doubleTapController.add(null);
}
