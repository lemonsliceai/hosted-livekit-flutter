// Avoid editing. Part of the interface to LemonSlice: updates from LemonSlice replace this file.

import 'package:flutter/foundation.dart';

import 'room.dart';

enum CallStatus { idle, connecting, live, ended, error }

/// Owns the call lifecycle: asking your backend for a room, and what state the call is in.
class LemonSliceCallController extends ChangeNotifier {
  LemonSliceCallController(this.request);

  /// Read at call time, so it can be replaced without restarting anything.
  RoomRequest request;

  CallStatus _status = CallStatus.idle;
  String? _errorMessage;
  RoomConnection? _connection;
  CancelToken? _cancel;
  bool _disposed = false;

  CallStatus get status => _status;

  /// Last error, for your own logging or UI.
  String? get errorMessage => _errorMessage;
  RoomConnection? get connection => _connection;

  /// LemonSlice session ID for the active call, or null before one starts.
  String? get sessionId => _connection?.sessionId;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void start([StartCallOptions options = const StartCallOptions()]) {
    _cancel?.cancel();
    final cancel = CancelToken();
    _cancel = cancel;
    _status = CallStatus.connecting;
    _errorMessage = null;
    _notify();

    createRoom(request, options, cancel: cancel)
        .then((next) {
          if (cancel.isCancelled || _disposed) return;
          _connection = next;
          _notify();
        })
        .catchError((Object error) {
          if (cancel.isCancelled || _disposed || error is RequestCancelled) return;
          debugPrint('[lemonslice] could not start the call: $error');
          _errorMessage = error is Exception
              ? error.toString().replaceFirst('Exception: ', '')
              : 'Could not start the call';
          _status = CallStatus.error;
          _notify();
        });
  }

  void end() {
    _cancel?.cancel();
    _connection = null;
    _status = CallStatus.ended;
    _notify();
  }

  /// Called once the avatar's video track arrives.
  void markLive() {
    if (_status == CallStatus.live) return;
    _status = CallStatus.live;
    _notify();
  }

  void onDisconnected() {
    _connection = null;
    if (_status != CallStatus.error) _status = CallStatus.ended;
    _notify();
  }

  void onError(String message) {
    debugPrint('[lemonslice] room error: $message');
    _connection = null;
    _errorMessage = message;
    _status = CallStatus.error;
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancel?.cancel();
    super.dispose();
  }
}
