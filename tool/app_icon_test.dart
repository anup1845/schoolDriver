// Renders the launcher icons from the app's own logo (AppLogoPainter):
//   flutter test tool/app_icon_test.dart
//
// Not part of `flutter test` (lives outside test/).
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:school_driver/core/widgets/app_logo.dart';

Future<void> _render(
  String path,
  int px,
  AppLogoPainter painter, {
  double inset = 0,
  double radius = 0,
}) async {
  final recorder = ui.PictureRecorder();
  final side = px * (1 - 2 * inset);
  final canvas = Canvas(recorder)..translate(px * inset, px * inset);
  if (radius > 0) {
    canvas.clipRRect(
      RRect.fromLTRBR(0, 0, side, side, Radius.circular(side * radius)),
    );
  }
  painter.paint(canvas, Size.square(side));
  final image = await recorder.endRecording().toImage(px, px);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
}

/// Width of an existing PNG, so each icon keeps its size.
int _width(File png) =>
    ByteData.sublistView(png.readAsBytesSync()).getUint32(16);

Iterable<File> _pngs(String dir) => Directory(dir).existsSync()
    ? Directory(dir)
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.png'))
    : const [];

void main() {
  testWidgets('launcher icons', (t) async {
    await t.runAsync(() async {
      const full = AppLogoPainter(markScale: .92);
      for (final f in _pngs('ios/Runner/Assets.xcassets/AppIcon.appiconset')) {
        await _render(f.path, _width(f), full);
      }
      for (final f in _pngs(
        'macos/Runner/Assets.xcassets/AppIcon.appiconset',
      )) {
        await _render(f.path, _width(f), full, inset: .098, radius: .225);
      }
      for (final f in [..._pngs('web'), ..._pngs('web/icons')]) {
        final maskable = f.path.contains('maskable');
        await _render(
          f.path,
          _width(f),
          maskable ? const AppLogoPainter(markScale: .74) : full,
          radius: maskable ? 0 : .225,
        );
      }

      const res = 'android/app/src/main/res';
      const densities = {
        'mdpi': 1.0,
        'hdpi': 1.5,
        'xhdpi': 2.0,
        'xxhdpi': 3.0,
        'xxxhdpi': 4.0,
      };
      for (final MapEntry(key: name, value: scale) in densities.entries) {
        final dir = '$res/mipmap-$name';
        await _render(
          '$dir/ic_launcher.png',
          (48 * scale).round(),
          full,
          inset: .04,
          radius: .225,
        );
        // Adaptive layers are 108 dp; launchers show the middle 72 dp.
        final layer = (108 * scale).round();
        await _render(
          '$dir/ic_launcher_background.png',
          layer,
          const AppLogoPainter(mark: false),
        );
        await _render(
          '$dir/ic_launcher_foreground.png',
          layer,
          const AppLogoPainter(background: false, markScale: .64),
        );
        await _render(
          '$dir/ic_launcher_monochrome.png',
          layer,
          const AppLogoPainter(
            background: false,
            markScale: .64,
            flat: Colors.white,
          ),
        );
      }
    });
  });
}
