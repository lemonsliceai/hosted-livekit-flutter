// Avoid editing. Part of the interface to LemonSlice: updates from LemonSlice replace this file.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:livekit_client/livekit_client.dart';

/// Agent → app notices.
const _agentEventsTopic = 'agent/events';

/// Countdown until the call ends for being quiet.
///
/// The agent sends one `idle_shutdown_warning` with `seconds_remaining`. This counts down from
/// that locally. `idle_shutdown_warning_dismissed` hides it, which happens when the agent speaks again.
class IdleCountdown extends ChangeNotifier {
  IdleCountdown(Room room, {required this.onElapsed}) {
    _listener = room.createListener()..on<DataReceivedEvent>(_onData);
  }

  /// Read when the countdown runs out, so it can be replaced at any time.
  VoidCallback onElapsed;
  late final EventsListener<RoomEvent> _listener;
  Timer? _timer;
  DateTime? _deadline;
  int? _seconds;

  /// Seconds until the call ends, or null while there is no warning.
  int? get seconds => _seconds;

  void _setSeconds(int? value) {
    if (_seconds == value) return;
    _seconds = value;
    notifyListeners();
  }

  void _onData(DataReceivedEvent event) {
    if (event.topic != _agentEventsTopic) return;
    Object? data;
    try {
      data = jsonDecode(utf8.decode(event.data));
    } catch (_) {
      return;
    }
    if (data is! Map) return;
    if (data['type'] == 'idle_shutdown_warning_dismissed') {
      _setDeadline(null);
      return;
    }
    if (data['type'] != 'idle_shutdown_warning' || data['limit_kind'] != 'idle') return;
    final remaining = data['seconds_remaining'];
    if (remaining is! num || !remaining.isFinite) return;
    _setDeadline(
      DateTime.now().add(Duration(milliseconds: (remaining.clamp(0, double.infinity) * 1000).round())),
    );
  }

  void _setDeadline(DateTime? deadline) {
    _timer?.cancel();
    _timer = null;
    _deadline = deadline;
    if (deadline == null) {
      _setSeconds(null);
      return;
    }
    _tick();
    if (_deadline != null) _timer = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
  }

  void _tick() {
    final deadline = _deadline;
    if (deadline == null) return;
    final left = (deadline.difference(DateTime.now()).inMilliseconds / 1000).ceil();
    if (left <= 0) {
      _timer?.cancel();
      _timer = null;
      _deadline = null;
      _setSeconds(null);
      onElapsed();
      return;
    }
    _setSeconds(left);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _listener.dispose();
    super.dispose();
  }
}
