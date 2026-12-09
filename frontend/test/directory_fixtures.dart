import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

Map<String, Object> place(int id, String name) => {
  'id': id,
  'name': name,
  'city': 'Cotonou',
  'country': 'Bénin',
  'coordinates': {'latitude': 6.37, 'longitude': 2.42},
};
http.Response page(List<Object> records, [String? cursor]) =>
    http.Response.bytes(
      utf8.encode(
        jsonEncode({
          'data': records,
          'meta': {'next_cursor': cursor},
        }),
      ),
      200,
    );
Future<void> tap(WidgetTester t, String label) async {
  final target = find.text(label).last;
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pumpAndSettle();
}

http.Response detail(Map<String, Object?> record) =>
    http.Response.bytes(utf8.encode(jsonEncode({'data': record})), 200);
