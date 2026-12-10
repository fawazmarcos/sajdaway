part of 'main.dart';

class _CityPicker extends StatefulWidget {
  const _CityPicker(this.api, this.current);
  final MosqueApi api;
  final City? current;
  @override
  State<_CityPicker> createState() => _CityPickerState();
}

class _CityPickerState extends State<_CityPicker> {
  Timer? _timer;
  late Future<List<City>> _cities = widget.api.cities('');
  String _prefix = '';
  void _load() {
    _timer?.cancel();
    setState(() {
      _timer = null;
      _cities = widget.api.cities(_prefix)..ignore();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 12,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Explorer une ville',
              style: TextStyle(
                fontFamily: 'Georgia',
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: pine,
              ),
            ),
            gap,
            TextField(
              maxLength: 100,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Nom de la ville',
                counterText: '',
              ),
              onChanged: (v) {
                _prefix = v.trim();
                _timer?.cancel();
                setState(
                  () =>
                      _timer = Timer(const Duration(milliseconds: 350), _load),
                );
              },
              onSubmitted: (_) => _load(),
            ),
            gap,
            FutureBuilder<List<City>>(
              future: _cities,
              builder: (context, snapshot) {
                if (_timer != null ||
                    snapshot.connectionState != ConnectionState.done) {
                  return const LinearProgressIndicator(
                    semanticsLabel: 'Recherche des villes',
                  );
                }
                if (snapshot.hasError) {
                  return SingleChildScrollView(
                    child: _ErrorState(onRetry: _load),
                  );
                }
                final cities = snapshot.requireData;
                if (cities.isEmpty) {
                  return const Text(
                    'Aucune ville avec une fiche publiée. Essayez un autre nom.',
                  );
                }
                return ListView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  itemCount: cities.length,
                  itemBuilder: (context, index) {
                    final city = cities[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.location_city_outlined,
                        color: pine,
                      ),
                      title: Text(city.name),
                      subtitle: Text(city.country),
                      trailing: city == widget.current
                          ? const Icon(Icons.check_circle, color: pine)
                          : const Icon(Icons.chevron_right),
                      onTap: () => Navigator.pop(context, city),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    ),
  );
}
