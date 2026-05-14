import 'package:flutter/widgets.dart';

import 'hero_video_background_stub.dart'
    if (dart.library.html) 'hero_video_background_web.dart'
    if (dart.library.io) 'hero_video_background_io.dart';

Widget buildHeroVideoBackground({required String src}) {
  return buildHeroVideoBackgroundImpl(src: src);
}
