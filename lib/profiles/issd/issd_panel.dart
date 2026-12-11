import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../common/dkc_widgets.dart' show PendingAddressesNote;
import '../game_profile.dart';

/// Bottom-screen panel for International Superstar Soccer Deluxe:
/// scoreboard, pitch minimap with the 22 players and the ball, match stats.
class IssdPanel extends StatelessWidget {
  const IssdPanel({super.key, required this.profile, required this.values});

  final GameProfile profile;
  final Map<String, int?> values;

  static const players = 22;
  static const homeColor = Color(0xFF4FC3F7);
  static const awayColor = Color(0xFFFF7043);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Scoreboard(values: values),
          const SizedBox(height: 20),
          Expanded(
            child: _Minimap(profile: profile, values: values),
          ),
          const SizedBox(height: 20),
          _StatRow(label: 'shots'.tr, home: values['home_shots'], away: values['away_shots']),
          _StatRow(
              label: 'corners'.tr, home: values['home_corners'], away: values['away_corners']),
          _StatRow(label: 'fouls'.tr, home: values['home_fouls'], away: values['away_fouls']),
          const SizedBox(height: 12),
          PendingAddressesNote(profile: profile),
        ],
      ),
    );
  }
}

String _n(int? v) => v == null ? '?' : '$v';

class _Scoreboard extends StatelessWidget {
  const _Scoreboard({required this.values});
  final Map<String, int?> values;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final min = values['time_min'];
    final sec = values['time_sec'];
    final clock = min == null || sec == null
        ? '?:??'
        : '$min:${sec.toString().padLeft(2, '0')}';
    final half = values['half'];
    Widget team(String key, int? id, Color c) => Expanded(
          child: Column(children: [
            Icon(Icons.shield, color: c, size: 32),
            Text(key.tr, style: t.labelLarge),
            Text(id == null ? '' : 'team_n'.trParams({'n': '$id'}),
                style: t.labelSmall),
          ]),
        );
    return Row(
      children: [
        team('home', values['home_team'], IssdPanel.homeColor),
        Column(children: [
          Text('${_n(values['home_score'])} - ${_n(values['away_score'])}',
              style: t.displaySmall?.copyWith(fontWeight: FontWeight.bold)),
          Text(clock, style: t.titleMedium),
          Text(half == null ? '' : 'period_n'.trParams({'n': '$half'}),
              style: t.labelMedium),
        ]),
        team('away', values['away_team'], IssdPanel.awayColor),
      ],
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.home, required this.away});
  final String label;
  final int? home;
  final int? away;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme.titleMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Expanded(child: Text(_n(home), style: t, textAlign: TextAlign.center)),
        Expanded(flex: 2, child: Text(label, textAlign: TextAlign.center)),
        Expanded(child: Text(_n(away), style: t, textAlign: TextAlign.center)),
      ]),
    );
  }
}

/// Pitch scaled to the box. Positions are mapped with the profile's
/// pitch_min/max constants; until those are confirmed only the pitch shows.
class _Minimap extends StatelessWidget {
  const _Minimap({required this.profile, required this.values});
  final GameProfile profile;
  final Map<String, int?> values;

  @override
  Widget build(BuildContext context) {
    final c = profile.constants;
    final bounds = [c['pitch_min_x'], c['pitch_max_x'], c['pitch_min_y'], c['pitch_max_y']];
    final mapped = !bounds.contains(null);
    return Stack(
      alignment: Alignment.center,
      children: [
        AspectRatio(
          aspectRatio: 105 / 68,
          child: CustomPaint(
            painter: _PitchPainter(
              values: values,
              bounds: mapped ? bounds.cast<int>() : null,
            ),
          ),
        ),
        if (!mapped)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            color: Colors.black54,
            child: Text('positions_pending'.tr, textAlign: TextAlign.center),
          ),
      ],
    );
  }
}

class _PitchPainter extends CustomPainter {
  _PitchPainter({required this.values, required this.bounds});

  final Map<String, int?> values;

  /// minX, maxX, minY, maxY in game units; null = not known yet.
  final List<int>? bounds;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas.drawRect(r, Paint()..color = const Color(0xFF0B3D1A));
    final line = Paint()
      ..color = Colors.white54
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRect(r.deflate(1), line);
    canvas.drawLine(Offset(size.width / 2, 0), Offset(size.width / 2, size.height), line);
    canvas.drawCircle(r.center, size.height * 0.135, line);
    final boxW = size.width * 16.5 / 105;
    final boxH = size.height * 40.3 / 68;
    final top = (size.height - boxH) / 2;
    canvas.drawRect(Rect.fromLTWH(0, top, boxW, boxH), line);
    canvas.drawRect(Rect.fromLTWH(size.width - boxW, top, boxW, boxH), line);

    final b = bounds;
    if (b == null) return;
    Offset? at(int? x, int? y) {
      if (x == null || y == null || b[1] == b[0] || b[3] == b[2]) return null;
      final fx = ((x - b[0]) / (b[1] - b[0])).clamp(0.0, 1.0);
      final fy = ((y - b[2]) / (b[3] - b[2])).clamp(0.0, 1.0);
      return Offset(fx * size.width, fy * size.height);
    }

    final active = values['active_player'];
    for (var i = 0; i < IssdPanel.players; i++) {
      final p = at(values['player_x.$i'], values['player_y.$i']);
      if (p == null) continue;
      final home = i < IssdPanel.players ~/ 2;
      canvas.drawCircle(p, 7,
          Paint()..color = home ? IssdPanel.homeColor : IssdPanel.awayColor);
      if (home && i == active) {
        canvas.drawCircle(p, 11, line..color = Colors.white);
      }
    }
    final ball = at(values['ball_x'], values['ball_y']);
    if (ball != null) {
      canvas.drawCircle(ball, 5, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_PitchPainter old) => true;
}
