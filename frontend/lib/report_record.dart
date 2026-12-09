part of 'main.dart';

enum ReportStatus {
  pending('En attente', Icons.schedule_rounded, Color(0xff865110)),
  resolved('Résolu', Icons.check_circle_outline_rounded, pine),
  dismissed('Classé sans suite', Icons.inventory_2_outlined, Color(0xff56576d));

  const ReportStatus(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;
}

class ReportRecord {
  ReportRecord.fromJson(Map<String, dynamic> data)
    : id = data['id'] as int,
      status = ReportStatus.values.byName(data['status'] as String),
      reason = ReportReason.values.firstWhere(
        (r) => r.code == data['reason'],
        orElse: () => ReportReason.other,
      ),
      photo = switch (data['target']) {
        'photo' => true,
        'mosque' => false,
        _ => throw const FormatException(),
      },
      number = data['photo_number'] as int?,
      place = data['mosque']?['name'] as String?,
      address =
          (data['mosque']?['address'] ?? data['mosque']?['city']) as String?,
      details = data['details'] as String?,
      reply = data['reply'] as String?,
      created = DateTime.parse(data['created_at'] as String).toLocal(),
      reviewed = DateTime.tryParse(
        data['reviewed_at'] as String? ?? '',
      )?.toLocal();

  final int id;
  final ReportStatus status;
  final ReportReason reason;
  final bool photo;
  final int? number;
  final String? place, address, details, reply;
  final DateTime created;
  final DateTime? reviewed;

  String get target => !photo
      ? 'Fiche'
      : number == null
      ? 'Photo retirée'
      : 'Photo $number';
  String get response => switch (status) {
    ReportStatus.pending => 'Notre équipe doit encore examiner ce signalement.',
    ReportStatus.resolved =>
      reply ?? 'Notre équipe a marqué ce signalement comme résolu.',
    ReportStatus.dismissed =>
      reply ?? 'Notre équipe a classé ce signalement sans suite.',
  };
}

typedef ReportPage = ({List<ReportRecord> records, int? next});

extension ReportHistoryApi on MosqueApi {
  Future<ReportPage> myReports(String token, {int? before}) async {
    final uri = Uri.parse('${MosqueApi.baseUrl}/reports/mine').replace(
      queryParameters: before == null ? null : {'before_id': '$before'},
    );
    final response = await _client
        .get(
          uri,
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode == 401) throw SessionExpired();
    if (response.statusCode == 429) {
      throw const FormFailure('Trop de demandes. Réessayez dans une minute.');
    }
    if (response.statusCode != 200) {
      throw const FormFailure(
        'Signalements indisponibles. Réessayez plus tard.',
      );
    }
    try {
      final body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final records = (body['data'] as List)
          .cast<Map<String, dynamic>>()
          .map(ReportRecord.fromJson)
          .toList();
      final next = body['next_before_id'] as int?;
      if (next != null &&
          (records.isEmpty ||
              next != records.last.id ||
              next <= 0 ||
              before != null && next >= before)) {
        throw const FormatException();
      }
      return (records: records, next: next);
    } on TypeError {
      throw const FormatException();
    } on ArgumentError {
      throw const FormatException();
    }
  }
}
