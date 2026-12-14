import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

final RouteObserver<PageRoute<dynamic>> pageAudioRouteObserver =
    RouteObserver<PageRoute<dynamic>>();

class PageAudioController with RouteAware {
  PageAudioController(this.assetPath) {
    _completionSubscription = _player.onPlayerComplete.listen((_) {
      if (!_isActive || _isDisposed) return;

      _replayTimer?.cancel();
      _replayTimer = Timer(const Duration(seconds: 30), () {
        if (_isActive && !_isDisposed) unawaited(_play());
      });
    });
  }

  final String assetPath;
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<void>? _completionSubscription;
  Timer? _replayTimer;
  PageRoute<dynamic>? _route;
  bool _isActive = false;
  bool _isDisposed = false;

  void attach(BuildContext context) {
    final route = ModalRoute.of(context);
    if (route is! PageRoute<dynamic> || identical(route, _route)) return;

    if (_route != null) pageAudioRouteObserver.unsubscribe(this);
    _route = route;
    pageAudioRouteObserver.subscribe(this, route);
    if (route.isCurrent) _activate();
  }

  @override
  void didPush() => _activate();

  @override
  void didPopNext() => _activate();

  @override
  void didPushNext() => _deactivate();

  @override
  void didPop() => _deactivate();

  void _activate() {
    if (_isActive || _isDisposed) return;
    _isActive = true;
    _replayTimer?.cancel();
    unawaited(_play());
  }

  void _deactivate() {
    if (!_isActive || _isDisposed) return;
    _isActive = false;
    _replayTimer?.cancel();
    unawaited(_stop());
  }

  Future<void> _play() async {
    if (!_isActive || _isDisposed) return;

    try {
      await _player.play(AssetSource(assetPath));
    } catch (error) {
      debugPrint('Không phát được âm thanh $assetPath: $error');
    }
  }

  Future<void> _stop() async {
    try {
      await _player.stop();
    } catch (error) {
      debugPrint('Không dừng được âm thanh $assetPath: $error');
    }
  }

  void dispose() {
    _isDisposed = true;
    _isActive = false;
    _replayTimer?.cancel();
    pageAudioRouteObserver.unsubscribe(this);
    unawaited(_completionSubscription?.cancel());
    unawaited(_player.dispose());
  }
}
