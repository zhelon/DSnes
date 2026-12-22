import 'package:flutter/material.dart';

import '../../ui/app_theme.dart';

/// One stretch of a level path, such as a scene of a side-scrolling stage.
class PathSection {
  const PathSection(this.weight, {this.boss = false});

  /// Share of the path, in any unit (screen pixels scrolled work well).
  final double weight;

  /// Drawn as the boss at the end of the path.
  final bool boss;
}

/// A point of interest on the path, such as food.
class PathMarker {
  const PathMarker({required this.section, required this.at, this.color = Snes.green});

  /// Index of the section it sits in.
  final int section;

  /// Position within the section, 0-1.
  final double at;

  final Color color;
}

/// Where the player is: a section and how far through it (0-1).
class PathPosition {
  const PathPosition(this.section, this.at);
  final int section;
  final double at;
}

/// Turns a position on the sections into a fraction of the whole path.
double pathFraction(List<PathSection> sections, int section, double at) {
  final total = sections.fold<double>(0, (s, x) => s + x.weight);
  if (total <= 0 || section < 0) return 0;
  if (section >= sections.length) return 1;
  var before = 0.0;
  for (var i = 0; i < section; i++) {
    before += sections[i].weight;
  }
  return ((before + sections[section].weight * at.clamp(0.0, 1.0)) / total).clamp(0.0, 1.0);
}

/// A horizontal path through a level: the sections as segments, what has been
/// covered filled in, markers for points of interest and a dot for the player.
class LevelPath extends StatelessWidget {
  const LevelPath({
    super.key,
    required this.sections,
    required this.position,
    this.markers = const [],
    this.color = Snes.purple,
    this.height = 22,
  });

  final List<PathSection> sections;

  /// Null when the position is unknown: the path is drawn empty.
  final PathPosition? position;
  final List<PathMarker> markers;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: CustomPaint(
      painter: _PathPainter(
        sections: sections,
        progress: position == null ? null : pathFraction(sections, position!.section, position!.at),
        markers: [for (final m in markers) (pathFraction(sections, m.section, m.at), m.color)],
        color: color,
      ),
      size: Size.infinite,
    ),
  );
}

class _PathPainter extends CustomPainter {
  _PathPainter({required this.sections, required this.progress, required this.markers, required this.color});

  final List<PathSection> sections;
  final double? progress;
  final List<(double, Color)> markers;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.height / 2;
    final left = r;
    final width = size.width - 2 * r;
    final y = size.height / 2;
    final track = size.height * 0.28;
    final rail = Paint()
      ..color = Snes.surfaceHigh
      ..strokeWidth = track
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(left, y), Offset(left + width, y), rail);
    final p = progress;
    if (p != null && p > 0) {
      final fill = Paint()
        ..color = color
        ..strokeWidth = track
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(left, y), Offset(left + width * p, y), fill);
    }
    // Section boundaries.
    final total = sections.fold<double>(0, (s, x) => s + x.weight);
    if (total > 0) {
      var acc = 0.0;
      final tick = Paint()
        ..color = Snes.edge
        ..strokeWidth = 2;
      for (var i = 0; i < sections.length - 1; i++) {
        acc += sections[i].weight;
        final x = left + width * acc / total;
        canvas.drawLine(Offset(x, y - r * 0.7), Offset(x, y + r * 0.7), tick);
      }
      if (sections.isNotEmpty && sections.last.boss) {
        final x = left + width * (total - sections.last.weight / 2) / total;
        canvas.drawCircle(Offset(x, y), r * 0.45, Paint()..color = Snes.red);
      }
    }
    for (final (at, c) in markers) {
      final x = left + width * at;
      final s = r * 0.5;
      final path = Path()
        ..moveTo(x, y - s)
        ..lineTo(x + s, y)
        ..lineTo(x, y + s)
        ..lineTo(x - s, y)
        ..close();
      canvas.drawPath(path, Paint()..color = c);
    }
    if (p != null) {
      final c = Offset(left + width * p, y);
      canvas.drawCircle(c, r * 0.8, Paint()..color = Snes.text);
      canvas.drawCircle(c, r * 0.55, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_PathPainter old) =>
      old.progress != progress || old.sections != sections || old.markers.length != markers.length || old.color != color;
}
