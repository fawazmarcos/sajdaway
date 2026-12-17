import 'package:flutter/material.dart';

/// Shared cover artwork with a scrim to keep the schedule readable over the sky.
class PrayerArtwork extends StatelessWidget {
  const PrayerArtwork({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(22),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        color: Color(0xff133d34),
        image: DecorationImage(
          image: AssetImage('assets/places/cotonou.webp'),
          fit: BoxFit.cover,
        ),
      ),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
            colors: [Color(0xe60a2621), Color(0x990a2621), Color(0x500a2621)],
          ),
        ),
        child: Material(type: MaterialType.transparency, child: child),
      ),
    ),
  );
}
