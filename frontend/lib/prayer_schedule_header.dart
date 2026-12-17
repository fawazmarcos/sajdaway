part of 'prayer_schedule.dart';

class _ScheduleHeader extends StatelessWidget {
  const _ScheduleHeader({
    required this.place,
    required this.day,
    required this.next,
    required this.choose,
  });
  final PrayerPlace place;
  final PrayerDay day;
  final UpcomingPrayer? next;
  final VoidCallback choose;

  @override
  Widget build(BuildContext context) {
    final event = next;
    return Material(
      color: pine,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Tooltip(
              message: 'Choisir une ville',
              child: InkWell(
                onTap: choose,
                borderRadius: BorderRadius.circular(12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.place_outlined,
                        color: Color(0xffffdc98),
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          place.name,
                          style: const TextStyle(
                            color: Color(0xffffdc98),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Icon(Icons.expand_more, color: Colors.white),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(color: Colors.white24),
            if (event != null)
              Semantics(
                container: true,
                label: _upcomingText(event),
                excludeSemantics: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    Text(
                      event.incompleteDay
                          ? 'Prochain horaire disponible'
                          : 'Prochaine prière',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      runSpacing: 2,
                      spacing: 12,
                      children: [
                        Text(
                          '${event.name}${event.tomorrow ? ' demain' : ''}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontFamily: 'Georgia',
                            fontSize: 30,
                          ),
                        ),
                        Text(
                          TimeOfDay.fromDateTime(event.time).format24(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            Text(
              'Heure locale · ${day.date.timeZoneName}',
              style: const TextStyle(color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaceNotice extends StatelessWidget {
  const _PlaceNotice(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xfff4eee2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.location_off_outlined, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    ),
  );
}
