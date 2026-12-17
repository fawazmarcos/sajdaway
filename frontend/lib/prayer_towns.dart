part of 'prayer_schedule.dart';

typedef _Town = ({
  String name,
  String ascii,
  String country,
  String region,
  PrayerPlace place,
});

List<_Town> _parse(String data) => [
  for (final line in data.split('\n'))
    if (line.split('\t') case [
      final name,
      final ascii,
      final country,
      final region,
      final lat,
      final lon,
      final zone,
    ])
      (
        name: name,
        ascii: ascii,
        country: country,
        region: region,
        place: PrayerPlace(
          '$name · $country',
          double.parse(lat),
          double.parse(lon),
          zone,
        ),
      ),
];
Future<List<_Town>> _loadTowns() async =>
    compute(_parse, await rootBundle.loadString('assets/prayer/cities.tsv'));
final _towns = _loadTowns();

class _TownPicker extends StatefulWidget {
  const _TownPicker();
  @override
  State<_TownPicker> createState() => _TownPickerState();
}

class _TownPickerState extends State<_TownPicker> {
  String query = '';
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      0,
      20,
      MediaQuery.viewInsetsOf(context).bottom + 10,
    ),
    child: SizedBox(
      height: MediaQuery.sizeOf(context).height * .55,
      child: Column(
        children: [
          TextField(
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Nom de la ville'),
            onChanged: (v) => setState(() => query = v.trim().toLowerCase()),
          ),
          Expanded(
            child: FutureBuilder<List<_Town>>(
              future: _towns,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Catalogue de villes indisponible.'),
                  );
                }
                if (!snapshot.hasData) {
                  return const SingleChildScrollView(
                    child: _ScheduleRowsPlaceholder(count: 4),
                  );
                }
                if (query.isEmpty) {
                  return const Center(
                    child: Text('Saisissez le nom de votre ville.'),
                  );
                }
                final items = snapshot.requireData
                    .where(
                      (t) =>
                          t.name.toLowerCase().startsWith(query) ||
                          t.ascii.toLowerCase().startsWith(query),
                    )
                    .toList();
                if (items.isEmpty) {
                  return const Center(
                    child: Text(
                      'Aucune ville trouvée. Essayez une ville voisine.',
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final t = items[i];
                    return ListTile(
                      title: Text(t.name),
                      subtitle: Text(
                        [
                          t.region,
                          t.country,
                        ].where((v) => v.isNotEmpty).join(', '),
                      ),
                      onTap: () => Navigator.pop(context, t),
                    );
                  },
                );
              },
            ),
          ),
          const Text(
            'Villes · GeoNames (CC BY 4.0)',
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
    ),
  );
}
