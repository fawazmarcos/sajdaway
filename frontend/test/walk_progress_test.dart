import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajdaway/walk_progress.dart';

void main() {
  test('Projection sur une rue, retour en arrière et écart latéral', () {
    final path = WalkPath(const [
      LatLng(0, 0),
      LatLng(0, .001),
      LatLng(.001, .001),
    ]);
    expect(path.project(const LatLng(.0005, .001)).fraction, closeTo(.75, .01));
    expect(path.project(const LatLng(0, .0005)).fraction, closeTo(.25, .01));
    expect(path.project(const LatLng(.003, .001)).offset, greaterThan(200));
  });
  test('Passage du méridien 180 et points répétés', () {
    final path = WalkPath(const [
      LatLng(0, 179.999),
      LatLng(0, 179.999),
      LatLng(0, -179.999),
    ]);
    expect(path.project(const LatLng(0, 180)).fraction, closeTo(.5, .01));
  });
}
