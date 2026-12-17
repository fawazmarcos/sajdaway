import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show IconData, Icons;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:timezone/timezone.dart' as tz;

import 'prayer_clock.dart';

const reminderPrayers = [0, 2, 3, 4, 5];
const reminderDays = 12; // Five daily reminders leave room below the iOS limit.
const _key = 'sajdaway.reminders.v1';

enum ReminderTone {
  simple(
    'Notification simple',
    'Son habituel du téléphone',
    Icons.notifications_none_rounded,
  ),
  short(
    'Adhan court',
    'Extrait de 16 secondes au moment de la prière',
    Icons.graphic_eq,
  ),
  full(
    'Adhan complet',
    'Dans SajdaWay, lecture intégrale. Sur l’écran verrouillé, extrait de 16 s puis lecture intégrale au toucher.',
    Icons.headphones_outlined,
  );

  const ReminderTone(this.label, this.description, this.icon);
  final String label, description;
  final IconData icon;
}

class ReminderSettings {
  const ReminderSettings({
    this.place,
    this.followGps = true,
    this.enabled = const {},
    this.tones = const {},
  });
  final PrayerPlace? place;
  final bool followGps;
  final Set<int> enabled;
  final Map<int, ReminderTone> tones;
  ReminderTone toneFor(int i) => tones[i] ?? ReminderTone.simple;
  ReminderSettings copyWith({
    PrayerPlace? place,
    bool? followGps,
    Set<int>? enabled,
    Map<int, ReminderTone>? tones,
  }) => ReminderSettings(
    place: place ?? this.place,
    followGps: followGps ?? this.followGps,
    enabled: enabled ?? this.enabled,
    tones: tones ?? this.tones,
  );

  String encode() => jsonEncode({
    if (place case final p?) 'place': [p.name, p.latitude, p.longitude, p.zone],
    'tones': {
      for (final item in tones.entries) item.key.toString(): item.value.name,
    },
    'gps': followGps,
    'prayers': enabled.toList(),
  });

  factory ReminderSettings.decode(String raw) {
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final coords = data['place'];
    final p = switch (coords) {
      [String name, num lat, num lon, String zone]
          when lat.abs() <= 90 && lon.abs() <= 180 && hasPrayerZone(zone) =>
        PrayerPlace(name, lat.toDouble(), lon.toDouble(), zone),
      null => null,
      _ => throw const FormatException('Lieu de rappel invalide'),
    };
    return ReminderSettings(
      place: p,
      tones: {
        for (final i in reminderPrayers)
          if (data['tones'] case final Map entries)
            i: ?ReminderTone.values
                .where((t) => t.name == entries[i.toString()])
                .firstOrNull,
      },
      followGps: data['gps'] == true,
      enabled: reminderPrayers
          .where((data['prayers'] as List).contains)
          .toSet(),
    );
  }
}

typedef PrayerAlert = ({int id, int index, tz.TZDateTime time});

List<PrayerAlert> planPrayerReminders(ReminderSettings settings, DateTime now) {
  final p = settings.place;
  if (p == null || settings.enabled.isEmpty) return [];
  final today = PrayerDay.at(p, now).date;
  final alerts = <PrayerAlert>[];
  for (var offset = -1; offset < reminderDays; offset++) {
    final date = tz.TZDateTime(
      today.location,
      today.year,
      today.month,
      today.day + offset,
      12,
    );
    final hours = PrayerDay.at(p, date).hours;
    for (final index in reminderPrayers.where(settings.enabled.contains)) {
      final hour = hours[index];
      if (hour == null) continue;
      final time = tz.TZDateTime.fromMillisecondsSinceEpoch(
        tz.UTC,
        hour.millisecondsSinceEpoch ~/ 60000 * 60000,
      );
      if (!time.isAfter(now)) continue;
      alerts.add((
        id: ((date.year * 100 + date.month) * 100 + date.day) * 10 + index,
        index: index,
        time: time,
      ));
    }
  }
  alerts.sort((a, b) => a.time.compareTo(b.time));
  return alerts;
}

final prayerReminders = PrayerReminders();

class PrayerReminders {
  final _plugin = FlutterLocalNotificationsPlugin();
  final _storage = const FlutterSecureStorage();
  Future<void> _tail = Future.value();
  Future<void>? _initializing;
  VoidCallback? onFullAdhan;
  Future<void> listenForLaunch() async {
    await _init();
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true) {
      _handleTap(launch?.notificationResponse);
    }
  }

  void _handleTap(NotificationResponse? response) {
    if (response?.payload?.endsWith(':tone=full') == true) onFullAdhan?.call();
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  Future<void> _init() =>
      _initializing ??= _initialize().onError((Object error, StackTrace stack) {
        _initializing = null;
        Error.throwWithStackTrace(error, stack);
      });
  Future<void> _initialize() async {
    await _plugin.initialize(
      onDidReceiveNotificationResponse: _handleTap,
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_prayer_reminder'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
  }

  Future<bool> allowed({bool request = false}) async {
    await _init();
    if (_android case final android?) {
      return (request
              ? await android.requestNotificationsPermission()
              : await android.areNotificationsEnabled()) ==
          true;
    }
    if (request) {
      return await _ios?.requestPermissions(
            alert: true,
            sound: true,
            badge: false,
          ) ==
          true;
    }
    return (await _ios?.checkPermissions())?.isEnabled == true;
  }

  Future<bool> precise() async =>
      await _android?.canScheduleExactNotifications() ?? true;
  Future<void> requestPrecision() async {
    await _android?.requestExactAlarmsPermission();
  }

  Future<ReminderSettings> read() async {
    final raw = await _storage.read(key: _key);
    return raw == null
        ? const ReminderSettings()
        : ReminderSettings.decode(raw);
  }

  // Resume, GPS and manual changes can overlap. Apply each to the latest saved intent.
  Future<void> update(ReminderSettings Function(ReminderSettings) transform) {
    final next = _tail.then((_) async {
      final before = await read();
      final desired = transform(before);
      if (desired.encode() != before.encode()) {
        await _storage.write(key: _key, value: desired.encode());
      }
      if (before.enabled.isEmpty &&
          desired.enabled.isEmpty &&
          identical(desired, before) &&
          before.place == null) {
        return;
      }
      await _sync(desired);
    });
    _tail = next.catchError((Object _) {});
    return next;
  }

  Future<void> refresh({
    required Future<PrayerPlace?> Function() readGps,
  }) async {
    try {
      final initial = await read();
      PrayerPlace? gps;
      if (initial.followGps && initial.enabled.isNotEmpty) {
        try {
          gps = await readGps().timeout(const Duration(seconds: 22));
        } on Exception {
          // Renew at the last confirmed place when a fresh fix is unavailable.
        }
      }
      await update(
        (s) => s.followGps && s.enabled.isNotEmpty && gps != null
            ? s.copyWith(place: gps)
            : s,
      );
    } on Exception catch (e) {
      debugPrint('Synchronisation des rappels différée (${e.runtimeType}).');
    }
  }

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'prayer_entries',
      'Heures de prière',
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: DarwinNotificationDetails(
      presentSound: true,
      threadIdentifier: 'prayer-entries',
    ),
  );

  static const _shortDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'prayer_adhan_short',
      'Adhan court',
      importance: Importance.high,
      priority: Priority.high,
      sound: RawResourceAndroidNotificationSound('adhan_short'),
    ),
    iOS: DarwinNotificationDetails(
      sound: 'adhan_intro.caf',
      presentSound: true,
      threadIdentifier: 'prayer-entries',
    ),
  );
  static NotificationDetails detailsFor(ReminderTone tone) =>
      tone == ReminderTone.simple ? _details : _shortDetails;

  Future<void> _sync(ReminderSettings desired) async {
    await _init();
    final exact = await precise();
    final events = {
      for (final a in planPrayerReminders(desired, DateTime.now())) a.id: a,
    };
    final existing = {
      for (final p in await _plugin.pendingNotificationRequests())
        if (p.payload?.startsWith('prayer:') == true) p.id: p.payload,
    };
    for (final id in existing.keys.where((id) => !events.containsKey(id))) {
      await _plugin.cancel(id: id);
    }
    for (final a in events.values) {
      final name = desired.place!.name;
      final tone = desired.toneFor(a.index);
      final payload =
          'prayer:${a.time.millisecondsSinceEpoch}:$name:$exact:audio3:tone=${tone.name}';
      if (existing[a.id] == payload) continue;
      if (!a.time.isAfter(DateTime.now())) continue;
      await _plugin.zonedSchedule(
        id: a.id,
        scheduledDate: a.time,
        title: 'C’est l’heure de ${prayerLabels[a.index]}',
        body: tone == ReminderTone.full
            ? 'Touchez pour écouter l’adhan complet.'
            : name == 'Ma position'
            ? 'Selon votre dernière position.'
            : name,
        payload: payload,
        notificationDetails: detailsFor(tone),
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  Future<void> sample({
    ReminderTone tone = ReminderTone.simple,
    String? prayer,
  }) async {
    await _plugin.zonedSchedule(
      id: 90001,
      payload: 'sample:tone=${tone.name}',
      scheduledDate: tz.TZDateTime.now(tz.UTC).add(const Duration(seconds: 30)),
      title: prayer == null
          ? 'Rappel de test · SajdaWay'
          : 'Rappel de test · $prayer',
      body: tone == ReminderTone.full
          ? 'Touchez pour écouter l’adhan complet.'
          : tone.label,
      notificationDetails: detailsFor(tone),
      androidScheduleMode: await precise()
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }
}
