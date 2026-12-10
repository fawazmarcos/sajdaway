import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:sajdaway/main.dart';
import 'package:sajdaway/photo_selection.dart';

import 'directory_fixtures.dart';

void main() {
  testWidgets(
    'Couverture, agrandissement, déplacement, retrait puis annulation sur écran étroit',
    (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final selection = PhotoSelection();
      for (int i = 0; i < 5; i++) {
        selection.files.add(
          img.encodeJpg(img.Image(width: 12 + i, height: 20)),
        );
      }
      final first = selection.files.first;
      await t.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(1.4)),
            child: child!,
          ),
          home: ContributionPage(selection: selection),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Ajouter des photos'), findsNothing);
      final down = find.byTooltip('Options de la photo 1');
      await t.ensureVisible(down);
      await t.pumpAndSettle();
      await t.tap(down);
      await t.pumpAndSettle();
      await tap(t, 'Reculer dans la galerie');
      expect(selection.files[1], same(first));
      final preview = find.bySemanticsLabel('Agrandir la photo 2');
      await t.ensureVisible(preview);
      await t.pumpAndSettle();
      await t.tap(preview);
      await t.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsOneWidget);
      await t.tap(find.byType(CloseButton));
      await t.pumpAndSettle();
      final remove = find.byTooltip('Options de la photo 2');
      await t.ensureVisible(remove);
      await t.pumpAndSettle();
      await t.tap(remove);
      await t.pumpAndSettle();
      await tap(t, 'Retirer de la proposition');
      expect(selection.files, hasLength(4));
      expect(selection.files, isNot(contains(first)));
      await tap(t, 'Ajouter des photos');
      expect(find.text('Une place disponible'), findsOneWidget);
      Navigator.pop(t.element(find.text('Une place disponible')));
      await t.pumpAndSettle();
      expect(selection.files, hasLength(4));
    },
  );
}
