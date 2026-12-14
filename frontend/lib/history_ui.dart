part of 'main.dart';

String _historyDate(DateTime date) {
  const months = [
    'janv.',
    'févr.',
    'mars',
    'avr.',
    'mai',
    'juin',
    'juil.',
    'août',
    'sept.',
    'oct.',
    'nov.',
    'déc.',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

class _HistoryStatus extends StatelessWidget {
  const _HistoryStatus(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .09),
      borderRadius: BorderRadius.circular(9),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 16),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
              fontSize: 13,
            ),
          ),
        ),
      ],
    ),
  );
}

class _HistoryEmpty extends StatelessWidget {
  const _HistoryEmpty({
    required this.title,
    required this.message,
    required this.label,
    required this.art,
    required this.icon,
    required this.onPressed,
  });
  final String title, message, label, art;
  final IconData icon;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Image.asset(
            art,
            width: double.infinity,
            height: 148,
            fit: BoxFit.cover,
            alignment: const Alignment(0, -.35),
            excludeFromSemantics: true,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'Georgia',
            fontSize: 24,
            color: pine,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          message,
          style: const TextStyle(
            color: Color(0xff496057),
            height: 1.5,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: onPressed,
          icon: Icon(icon),
          label: Text(label),
        ),
      ],
    ),
  );
}

class _HistorySkeleton extends StatelessWidget {
  const _HistorySkeleton(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: label,
    child: Column(
      children: [
        for (var i = 0; i < 3; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FractionallySizedBox(
                  widthFactor: .60,
                  child: _PlaceholderBlock(20),
                ),
                SizedBox(height: 12),
                _PlaceholderBlock(20, width: 92),
                SizedBox(height: 12),
                FractionallySizedBox(
                  widthFactor: .78,
                  child: _PlaceholderBlock(12),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
