import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:sajdaway/main.dart';

void main() {
  testWidgets('Explorer, agrandir et retrouver le repère', (t) async {
    const point = LatLng(6.3703, 2.3912);
    await t.pumpWidget(
      const MaterialApp(
        home: WalkingRoutePage(
          mosque: Mosque(
            id: 1,
            name: 'Lieu de test',
            address: null,
            description: null,
            position: point,
            lastVerifiedAt: null,
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    MapController map() =>
        t.widget<FlutterMap>(find.byType(FlutterMap)).mapController!;
    Future<void> press(String label) async {
      await t.tap(find.byTooltip(label));
      await t.pumpAndSettle();
    }

    final start = map().camera.zoom;
    await press('Zoom avant');
    expect(map().camera.zoom, start + 1);
    await press('Tourner la carte');
    expect(map().camera.rotation, 45);
    await press('Agrandir la carte');
    expect(map().camera.rotation, 45);
    expect(map().camera.zoom, start + 1);
    await t.drag(find.byType(FlutterMap), const Offset(80, 0));
    await t.pumpAndSettle();
    expect(map().camera.center, isNot(point));
    await press('Nord en haut');
    expect(map().camera.rotation, 0);
    await press('Recentrer sur l’entrée');
    expect(map().camera.center, point);
    await press('Zoom arrière');
    expect(map().camera.zoom, 15);
    await press('Voir tout le trajet');
    expect(map().camera.zoom, 16);
    await press('Réduire la carte');
    expect(find.text('Itinéraire à pied'), findsOneWidget);
    await press('Agrandir la carte');
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byTooltip('Agrandir la carte'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
