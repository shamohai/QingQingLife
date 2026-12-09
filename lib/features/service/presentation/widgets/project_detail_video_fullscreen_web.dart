import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

VoidCallback bindWebVideoFullscreen(String videoUrl) {
  web.HTMLVideoElement? fullscreenVideo;
  final clickListener = ((web.Event event) {
    final target = event.target;
    if (target == null || !target.isA<web.HTMLVideoElement>()) return;
    final video = target as web.HTMLVideoElement;
    if (video.src != videoUrl && video.currentSrc != videoUrl) return;

    fullscreenVideo = video;
    video.controls = true;
    unawaited(
      video.requestFullscreen().toDart.catchError((Object error) {
        if (fullscreenVideo == video) {
          video.controls = false;
          fullscreenVideo = null;
        }
        web.console.error(error.toString().toJS);
        return null;
      }),
    );
  }).toJS;
  final fullscreenChangeListener = ((web.Event _) {
    final video = fullscreenVideo;
    if (video != null && web.document.fullscreenElement != video) {
      video.controls = false;
      fullscreenVideo = null;
    }
  }).toJS;

  web.document.addEventListener('click', clickListener);
  web.document.addEventListener('fullscreenchange', fullscreenChangeListener);

  return () {
    web.document.removeEventListener('click', clickListener);
    web.document.removeEventListener('fullscreenchange', fullscreenChangeListener);
    fullscreenVideo?.controls = false;
  };
}
