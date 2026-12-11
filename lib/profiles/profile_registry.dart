import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/memory/memory_source.dart';
import 'dkc2/dkc2_panel.dart';
import 'game_profile.dart';

/// Builds the bottom-screen widget of a profile from its decoded values.
typedef ProfileWidgetBuilder = Widget Function(
    GameProfile profile, Map<String, int?> values);

/// Every profile the app knows: JSON data + Dart widget, joined by id.
class ProfileRegistry {
  ProfileRegistry._(this.profiles);

  static const _assets = <String>[
    'assets/profiles/dkc2.json',
  ];

  static final Map<String, ProfileWidgetBuilder> _widgets = {
    'dkc2': (p, v) => Dkc2Panel(profile: p, values: v),
  };

  final List<GameProfile> profiles;

  static Future<ProfileRegistry> load([AssetBundle? bundle]) async {
    final b = bundle ?? rootBundle;
    final list = <GameProfile>[];
    for (final path in _assets) {
      final json = jsonDecode(await b.loadString(path)) as Map<String, dynamic>;
      list.add(GameProfile.fromJson(json));
    }
    return ProfileRegistry._(list);
  }

  GameProfile? match(CoreStatus status) {
    for (final p in profiles) {
      if (p.detection.matches(status)) return p;
    }
    return null;
  }

  static Widget? buildWidget(GameProfile p, Map<String, int?> values) =>
      _widgets[p.id]?.call(p, values);
}
