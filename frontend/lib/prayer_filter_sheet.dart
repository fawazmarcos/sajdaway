part of 'main.dart';

class _PrayerFilterSheet extends StatefulWidget {
  const _PrayerFilterSheet({required this.initial});
  final Set<PrayerFeature> initial;

  @override
  State<_PrayerFilterSheet> createState() => _PrayerFilterSheetState();
}

class _PrayerFilterSheetState extends State<_PrayerFilterSheet> {
  late final selected = {...widget.initial};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Filtres de prière',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: _pine,
                      fontFamily: 'Georgia',
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Fermer',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  const Text(
                    'Afficher les mosquées où tous les critères choisis sont confirmés.',
                  ),
                  const SizedBox(height: 16),
                  for (final field in PrayerFeature.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: CheckboxListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        tileColor: selected.contains(field)
                            ? const Color(0xffedf5f0)
                            : Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: selected.contains(field)
                                ? _pine
                                : const Color(0xffdedfd9),
                          ),
                        ),
                        secondary: Icon(field.icon, color: _pine),
                        title: Text(field.label),
                        value: selected.contains(field),
                        onChanged: (checked) => setState(() {
                          if (checked == true) {
                            selected.add(field);
                          } else {
                            selected.remove(field);
                          }
                        }),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton(
                  onPressed: selected.isEmpty
                      ? null
                      : () => setState(selected.clear),
                  child: const Text('Effacer'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, selected),
                    child: const Text('Appliquer'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
