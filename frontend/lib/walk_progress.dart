import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

/// Project a GPS fix onto the walking path so backtracking increases the
/// remaining distance too. Segment lengths are computed once per route.
class WalkPath {
  WalkPath(this.points) {
    for (var i = 1; i < points.length; i++) {
      lengths.add(lengths.last + const Distance()(points[i - 1], points[i]));
    }
  }
  final List<LatLng> points;
  final lengths = <double>[0];
  static double _longitude(double degrees) => (degrees + 540) % 360 - 180;

  ({double fraction, double offset}) project(LatLng fix) {
    double nearest = double.infinity, along = 0;
    final scale = math.cos(fix.latitude * math.pi / 180);
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i];
      final x = _longitude(a.longitude - fix.longitude) * scale;
      final y = a.latitude - fix.latitude;
      final dx = _longitude(b.longitude - a.longitude) * scale;
      final dy = b.latitude - a.latitude;
      final square = dx * dx + dy * dy;
      if (square == 0) continue;
      final t = (-(x * dx + y * dy) / square).clamp(0.0, 1.0);
      final offset =
          math.sqrt(math.pow(x + t * dx, 2) + math.pow(y + t * dy, 2)) * 111195;
      if (offset < nearest) {
        nearest = offset;
        along = lengths[i - 1] + t * (lengths[i] - lengths[i - 1]);
      }
    }
    return (
      fraction: lengths.last == 0 ? 0 : along / lengths.last,
      offset: nearest,
    );
  }
}
