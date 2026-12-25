/// Import rules for `lib/`, the Flutter counterpart of the backend's
/// `LayerTests`. See docs/CODING_STANDARD.md, section 2.
library;

final _directive = RegExp(
  r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
  multiLine: true,
);

const _layers = {'domain', 'data', 'presentation'};
const _generated = 'lib/core/localization/generated/';
const _prototype = {
  'lib/login_prototype.dart',
  'lib/login_intro.dart',
  'lib/we_can_logo.dart',
  'lib/get_started_prototype.dart',
  'lib/we_can_wordmark.dart',
};

/// Returns one message per broken rule. [path] is relative to the repository
/// root and uses forward slashes.
List<String> layerViolations(String path, String source) {
  if (_prototype.contains(path) || path.startsWith(_generated)) {
    return const [];
  }
  final parts = path.split('/');
  final area = parts.length > 2 ? parts[1] : '';
  final feature = area == 'features' && parts.length > 3 ? parts[2] : '';
  final layer = feature.isNotEmpty && parts.length > 4 ? parts[3] : '';
  final problems = <String>[];

  if (area.isEmpty && path != 'lib/main.dart') {
    problems.add('$path: only main.dart belongs directly in lib/');
  }
  if (area == 'features' && !_layers.contains(layer)) {
    problems.add('$path: put feature code in domain/, data/ or presentation/');
  }

  for (final match in _directive.allMatches(source)) {
    final uri = match.group(1)!;
    final reason = _whyForbidden(uri, area, feature, layer);
    if (reason != null) problems.add('$path: $uri ($reason)');
  }
  return problems;
}

String? _whyForbidden(String uri, String area, String feature, String layer) {
  if (!uri.contains(':')) return 'use package imports';

  const own = 'package:we_can/';
  if (!uri.startsWith(own)) {
    if (layer == 'domain' &&
        (!uri.startsWith('dart:') ||
            const {'dart:ui', 'dart:io', 'dart:html'}.contains(uri))) {
      return 'domain is plain Dart';
    }
    if (layer == 'presentation' && uri.startsWith('package:dio/')) {
      return 'presentation does not know about HTTP';
    }
    if (layer == 'data' &&
        (uri.startsWith('package:material_ui/') ||
            uri.startsWith('package:cupertino_ui/') ||
            uri == 'package:flutter/widgets.dart' ||
            uri == 'package:flutter/material.dart' ||
            uri == 'package:flutter/cupertino.dart')) {
      return 'data does not know about widgets';
    }
    return null;
  }

  final target = uri.substring(own.length);
  if (_prototype.contains('lib/$target')) return 'the prototype is not shared';
  final to = target.split('/');

  switch (area) {
    case 'core' when to.first != 'core':
      return 'core depends on nothing else in the app';
    case 'design_system' when to.first == 'app' || to.first == 'features':
      return 'design_system depends on neither app nor features';
    case 'features':
      if (to.first == 'app') return 'features do not depend on app';
      if (to.first == 'features' && to.length > 2) {
        if (to[1] != feature && to[2] != 'domain') {
          return 'another feature may only be used through its domain';
        }
        if (layer == 'domain' && to[2] != 'domain') {
          return 'domain depends only on domain';
        }
        if (layer == 'presentation' && to[2] == 'data') {
          return 'presentation uses domain contracts, not data';
        }
        if (layer == 'data' && to[2] == 'presentation') {
          return 'data does not depend on presentation';
        }
      }
      if (layer == 'domain' &&
          to.first != 'features' &&
          !target.startsWith('core/errors/')) {
        return 'domain may only use core/errors';
      }
      if (layer == 'data' && to.first == 'design_system') {
        return 'data does not know about widgets';
      }
      if (layer == 'presentation' && target.startsWith('core/network/')) {
        return 'presentation does not know about HTTP';
      }
  }
  return null;
}
