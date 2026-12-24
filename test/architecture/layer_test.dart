import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'layer_rules.dart';

void main() {
  test('every file in lib respects the layer rules', () {
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .toList();
    expect(files, isNotEmpty);
    expect([
      for (final file in files)
        ...layerViolations(
          file.path.replaceAll(r'\', '/'),
          file.readAsStringSync(),
        ),
    ], isEmpty);
  });

  const feature = 'lib/features/registration';
  const own = 'package:we_can';

  group('rejects', () {
    for (final (path, uri) in const [
      ('$feature/domain/a.dart', 'package:flutter/widgets.dart'),
      ('$feature/domain/a.dart', 'package:dio/dio.dart'),
      ('$feature/domain/a.dart', 'dart:io'),
      ('$feature/domain/a.dart', '$own/core/network/api_client.dart'),
      ('$feature/domain/a.dart', '$own/features/registration/data/b.dart'),
      (
        '$feature/data/a.dart',
        '$own/features/registration/presentation/b.dart',
      ),
      ('$feature/data/a.dart', 'package:material_ui/material_ui.dart'),
      (
        '$feature/presentation/a.dart',
        '$own/features/registration/data/b.dart',
      ),
      ('$feature/presentation/a.dart', 'package:dio/dio.dart'),
      ('$feature/presentation/a.dart', '$own/core/network/api_client.dart'),
      ('$feature/presentation/a.dart', '$own/app/app.dart'),
      (
        '$feature/presentation/a.dart',
        '$own/features/login/presentation/b.dart',
      ),
      ('$feature/presentation/a.dart', '../domain/b.dart'),
      ('$feature/presentation/a.dart', '$own/login_prototype.dart'),
      ('lib/core/a.dart', '$own/app/app.dart'),
      ('lib/core/a.dart', '$own/design_system/theme/app_theme.dart'),
      ('lib/design_system/a.dart', '$own/features/login/domain/b.dart'),
    ]) {
      test('$path importing $uri', () {
        expect(layerViolations(path, "import '$uri';"), hasLength(1));
      });
    }

    test('loose files', () {
      expect(layerViolations('lib/helpers.dart', ''), hasLength(1));
      expect(layerViolations('$feature/helpers.dart', ''), hasLength(1));
      expect(layerViolations('$feature/utils/a.dart', ''), hasLength(1));
    });
  });

  group('allows', () {
    for (final (path, uri) in const [
      ('$feature/domain/a.dart', 'dart:async'),
      ('$feature/domain/a.dart', '$own/core/errors/app_failure.dart'),
      ('$feature/domain/a.dart', '$own/features/registration/domain/b.dart'),
      ('$feature/data/a.dart', '$own/features/registration/domain/b.dart'),
      ('$feature/data/a.dart', '$own/core/network/api_client.dart'),
      ('$feature/presentation/a.dart', '$own/features/login/domain/b.dart'),
      (
        '$feature/presentation/a.dart',
        '$own/design_system/theme/app_theme.dart',
      ),
      ('lib/app/a.dart', '$own/features/registration/data/b.dart'),
    ]) {
      test('$path importing $uri', () {
        expect(layerViolations(path, "import '$uri';"), isEmpty);
      });
    }
  });
}
