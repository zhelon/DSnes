import '../common/level_path.dart';

/// The path through a stage of Mighty Morphin Power Rangers: The Movie,
/// measured on the AYN Thor (built-in emulator, USA ROM, 2026-12-22) by
/// playing it with RAM snapshots every half second. Each area scrolls on its
/// own: the camera ($0041) starts at about 256 and stops at the end of the
/// area; the next area starts again at 256. Only stage 1 is measured.
class MmprStagePath {
  const MmprStagePath({required this.areas, required this.sections, required this.food});

  /// The area byte ($0390) of each section, in order.
  final List<int> areas;

  final List<PathSection> sections;

  /// Camera range of each scrolling section; null for a section that does not
  /// scroll (a one-screen area or the boss).
  static const _scroll = <int, (int, int)>{0x01: (256, 3840), 0x02: (257, 5632)};

  final List<PathMarker> food;
}

/// Camera position where food is on the screen: its X less half a screen.
/// Kept off the ends of the section so the marker does not hide the line
/// between two areas.
double _foodAt(int area, int worldX) {
  final (start, end) = MmprStagePath._scroll[area]!;
  return ((worldX - 128 - start) / (end - start)).clamp(0.03, 0.97);
}

/// Stage 1: the street (area 1), the supermarket (area 2), the rooftop after
/// morphing (area 3, one screen) and Mirror Maniac (area 4).
final mmprStage1Path = MmprStagePath(
  areas: const [0x01, 0x02, 0x03, 0x04],
  sections: const [
    PathSection(3840 - 256),
    PathSection(5632 - 257),
    // The rooftop and the boss scroll little or not at all; they get more
    // room than their pixels so they can be told apart on the path.
    PathSection(900),
    PathSection(1400, boss: true),
  ],
  food: [
    // From a barrel at X 1152 in the street.
    PathMarker(section: 0, at: _foodAt(0x01, 1152)),
    // At the end of the street, where the camera stops.
    PathMarker(section: 0, at: _foodAt(0x01, 4021)),
    // In the supermarket.
    PathMarker(section: 1, at: _foodAt(0x02, 4129)),
  ],
);

/// The measured path of the stage the area byte belongs to, or null.
MmprStagePath? mmprPathFor(int? area) => area != null && area >= 0x01 && area <= 0x04 ? mmprStage1Path : null;

/// Where the player is on [path]: scrolling areas by the camera, the rooftop
/// halfway, and the boss area by the health taken off the boss
/// ([bossFraction] is the bar still left, 0-1; null before the bar shows).
PathPosition? mmprPathPosition(MmprStagePath path, int? area, int? camera, double? bossFraction) {
  final i = area == null ? -1 : path.areas.indexOf(area);
  if (i < 0) return null;
  if (path.sections[i].boss) return PathPosition(i, bossFraction == null ? 0 : 1 - bossFraction);
  final range = MmprStagePath._scroll[area];
  if (range == null) return PathPosition(i, 0.5);
  if (camera == null) return PathPosition(i, 0);
  final (start, end) = range;
  return PathPosition(i, ((camera - start) / (end - start)).clamp(0.0, 1.0));
}
