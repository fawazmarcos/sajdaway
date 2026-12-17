part of 'prayer_schedule.dart';

class _ScheduleSkeleton extends StatelessWidget {
  const _ScheduleSkeleton();

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Chargement des horaires de prière',
    liveRegion: true,
    child: const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: Color(0xffeff3ef),
            borderRadius: BorderRadius.all(Radius.circular(20)),
          ),
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBlock(14, width: 104),
                SizedBox(height: 24),
                SkeletonBlock(12, width: 96),
                SizedBox(height: 6),
                FractionallySizedBox(
                  widthFactor: .76,
                  child: SkeletonBlock(24),
                ),
                SizedBox(height: 8),
                SkeletonBlock(14, width: 140),
              ],
            ),
          ),
        ),
        SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: SkeletonBlock(16, width: 142),
        ),
        SizedBox(height: 8),
        _ScheduleRowsPlaceholder(count: 6),
      ],
    ),
  );
}

class _ScheduleRowsPlaceholder extends StatelessWidget {
  const _ScheduleRowsPlaceholder({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) => Column(
    children: List.generate(
      count,
      (index) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        child: Row(
          children: [
            SkeletonBlock(24, width: 24, radius: 12),
            SizedBox(width: 16),
            Flexible(child: SkeletonBlock(14, width: 100)),
            Spacer(),
            SkeletonBlock(16, width: 46),
          ],
        ),
      ),
    ),
  );
}
