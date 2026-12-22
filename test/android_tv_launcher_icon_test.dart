import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:fl_clash/common/constant.dart';
import 'package:flutter_test/flutter_test.dart';

String _androidAttribute(String source, String element, String attribute) {
  final elementTag = RegExp('<$element\\b[^>]*>').firstMatch(source)!.group(0)!;
  return RegExp(
    'android:$attribute="([^"]+)"',
  ).firstMatch(elementTag)!.group(1)!;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('TV launcher icons meet density-specific minimum sizes', () async {
    const expectedSizes = {
      'mdpi': 80,
      'hdpi': 120,
      'xhdpi': 160,
      'xxhdpi': 240,
      'xxxhdpi': 320,
    };

    for (final MapEntry(key: density, value: size) in expectedSizes.entries) {
      final file = File(
        'android/app/src/main/res/'
        'mipmap-television-$density/ic_launcher.webp',
      );
      expect(file.existsSync(), isTrue, reason: 'missing ${file.path}');

      final codec = await ui.instantiateImageCodec(await file.readAsBytes());
      final frame = await codec.getNextFrame();
      expect(
        (frame.image.width, frame.image.height),
        (size, size),
        reason: file.path,
      );
      frame.image.dispose();
      codec.dispose();
    }
  });

  test(
    'TV adaptive launcher icon references its background and raster foreground',
    () {
      final adaptiveIcon = _resource(
        'mipmap-television-anydpi-v26/ic_launcher',
      );
      expect(
        _androidAttribute(adaptiveIcon, 'foreground', 'drawable'),
        '@drawable/ic_launcher_foreground_tv',
      );
      expect(
        _androidAttribute(adaptiveIcon, 'background', 'drawable'),
        '@color/ic_launcher_background',
      );
      expect(
        File(
          '$_res/drawable-xxxhdpi/ic_launcher_foreground_tv.png',
        ).existsSync(),
        isTrue,
      );
    },
  );

  test('phone adaptive launcher icon references its raster drawables', () {
    final adaptiveIcon = _resource('mipmap-anydpi-v26/ic_launcher');
    expect(
      _androidAttribute(adaptiveIcon, 'background', 'drawable'),
      '@color/ic_launcher_background',
    );
    expect(
      _androidAttribute(adaptiveIcon, 'foreground', 'drawable'),
      '@drawable/ic_launcher_foreground',
    );
    expect(
      _androidAttribute(adaptiveIcon, 'monochrome', 'drawable'),
      '@drawable/ic_launcher_monochrome',
    );
    for (final name in ['ic_launcher_foreground', 'ic_launcher_monochrome']) {
      expect(File('$_res/drawable-xxxhdpi/$name.png').existsSync(), isTrue);
    }
  });

  test('the splash screen draws only the vector glyph', () {
    for (final styles in ['values-v27', 'values-night-v27']) {
      final source = _resource('$styles/styles');
      expect(
        RegExp(
          r'name="android:windowSplashScreenAnimatedIcon"[^>]*>([^<]+)<',
        ).firstMatch(source)![1],
        '@drawable/ic_splash',
        reason: styles,
      );
    }
    final splashGlyph = _inset('ic_splash').drawable;
    expect(_resource('drawable/$splashGlyph'), startsWith('<vector'));
    expect(_resource('drawable/$splashGlyph'), isNot(contains('stroke')));
    expect(
      _resource('drawable/ic_launcher_glyph'),
      contains('android:strokeColor'),
    );

    // An unplated splash icon is 288 dp and must fit a centered 192 dp circle.
    final glyph = _insetGlyph('ic_splash', 288);
    expect(glyph.bounds.center.dx, closeTo(144, 0.5));
    expect(glyph.bounds.center.dy, closeTo(144, 0.5));
    expect(glyph.bounds.height, closeTo(45.69 / 108 * 288, 0.5));
    expect(glyph.radius, lessThanOrEqualTo(96));
  });

  test('launcher shortcuts sit on the default primary color', () {
    final color = RegExp(
      r'<color name="shortcut_background">#([0-9A-F]{6})</color>',
    ).firstMatch(_resource('values/colors'))![1]!;
    expect(int.parse('FF$color', radix: 16), defaultPrimaryColor);
    for (final action in ['start', 'stop', 'toggle']) {
      final circle = RegExp(
        r'<path\b[^>]*>',
      ).firstMatch(_resource('drawable/ic_shortcut_$action'))![0]!;
      expect(
        _androidAttribute(circle, 'path', 'fillColor'),
        '@color/shortcut_background',
        reason: action,
      );
    }
  });
}

const _res = 'android/app/src/main/res';

String _resource(String name) => File('$_res/$name.xml').readAsStringSync();

({String drawable, double fraction}) _inset(String drawable) {
  final source = _resource('drawable/$drawable');
  final child = _androidAttribute(source, 'inset', 'drawable');
  expect(child, startsWith('@drawable/'));
  final inset = _androidAttribute(source, 'inset', 'inset');
  expect(inset, endsWith('%'));
  return (
    drawable: child.substring('@drawable/'.length),
    fraction: double.parse(inset.substring(0, inset.length - 1)) / 100,
  );
}

List<String> _layers(String drawable) => [
  for (final item in RegExp(
    r'<item android:drawable="@drawable/(\w+)"',
  ).allMatches(_resource('drawable/$drawable')))
    item[1]!,
];

/// The glyph of the vector under [drawable]'s inset, in dp of a [canvas] dp
/// square: its bounds and how far it reaches from the canvas center.
({ui.Rect bounds, double radius}) _insetGlyph(String drawable, double canvas) {
  final (drawable: child, :fraction) = _inset(drawable);
  var vector = _resource('drawable/$child');
  if (!vector.startsWith('<vector')) {
    vector = _resource('drawable/${_layers(child).last}');
  }
  expect(_androidAttribute(vector, 'vector', 'viewportWidth'), '240');
  expect(_androidAttribute(vector, 'vector', 'viewportHeight'), '240');
  double group(String name) =>
      double.parse(_androidAttribute(vector, 'group', name));
  final scale = group('scaleX');
  expect(group('scaleY'), scale);
  final dpPerUnit = canvas * (1 - 2 * fraction) / 240;
  final offset = canvas * fraction;
  ui.Offset place(ui.Offset p) => ui.Offset(
    offset + (p.dx * scale + group('translateX')) * dpPerUnit,
    offset + (p.dy * scale + group('translateY')) * dpPerUnit,
  );
  ui.Rect? bounds;
  var radius = 0.0;
  for (final extent in _extents(vector)) {
    final center = place(extent.center);
    final r = extent.radius * scale * dpPerUnit;
    final box = ui.Rect.fromCircle(center: center, radius: r);
    bounds = bounds?.expandToInclude(box) ?? box;
    radius = math.max(
      radius,
      (center - ui.Offset(canvas / 2, canvas / 2)).distance + r,
    );
  }
  return (bounds: bounds!, radius: radius);
}

/// The points and half-circle arcs that bound [vector]'s paths.
Iterable<({ui.Offset center, double radius})> _extents(String vector) sync* {
  for (final data in RegExp(r'android:pathData="([^"]+)"').allMatches(vector)) {
    var current = ui.Offset.zero;
    for (final command in RegExp(
      r'([A-Za-z])([^A-Za-z]*)',
    ).allMatches(data[1]!)) {
      expect('MLAZ'.split(''), contains(command[1]));
      final numbers = [
        for (final n in RegExp(r'-?[\d.]+').allMatches(command[2]!))
          double.parse(n[0]!),
      ];
      if (command[1] == 'Z') continue;
      final end = ui.Offset(
        numbers[numbers.length - 2],
        numbers[numbers.length - 1],
      );
      if (command[1] == 'A') {
        expect(numbers[0], numbers[1]);
        expect((end - current).distance, closeTo(2 * numbers[0], 0.05));
        yield (center: (current + end) / 2, radius: numbers[0]);
      } else {
        yield (center: end, radius: 0);
      }
      current = end;
    }
  }
}
