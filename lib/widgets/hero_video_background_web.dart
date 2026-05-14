// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:html' as html;
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';

final Set<String> _registeredVideoViews = <String>{};

Widget buildHeroVideoBackgroundImpl({required String src}) {
  final viewType = 'hero-video-$src';

  if (_registeredVideoViews.add(viewType)) {
    ui_web.platformViewRegistry.registerViewFactory(viewType, (int viewId) {
      final video = html.VideoElement()
        ..src = src
        ..autoplay = true
        ..loop = true
        ..muted = true
        ..controls = false
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.objectFit = 'cover'
        ..style.border = '0'
        ..setAttribute('preload', 'auto')
        ..setAttribute('playsinline', 'true');

      return video;
    });
  }

  return HtmlElementView(viewType: viewType);
}
