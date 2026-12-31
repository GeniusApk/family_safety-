import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Phase 2 parent screens: live location + today's route, home/school
/// places (geofences), filterable alerts, weekly report.
///
/// No Google Maps API key is needed in this phase: "Open in Google Maps"
/// deep-links to the Maps app/browser. An embedded map can come later.

String phase2TimeAgo(Timestamp? timestamp) {
  if (timestamp == null) return 'never';
  final diff = DateTime.now().difference(timestamp.toDate());
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  return '${diff.inDays}d ago';
}

String phase2FormatMinutes(int minutes) {
  if (minutes < 60) return '${minutes}m';
  return '${minutes ~/ 60}h ${minutes % 60}m';
}

String _clockTime(Timestamp? timestamp) {
  if (timestamp == null) return '';
  final t = timestamp.toDate();
  final hour = t.hour.toString().padLeft(2, '0');
  final minute = t.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

Future<void> _openInMaps(BuildContext context, double lat, double lng) async {
  final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$lat,$lng');
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Google Maps nahi khul paya / Could not open Maps')),
    );
  }
}

// ---------------------------------------------------------------------------
// Live location + today's route
// ---------------------------------------------------------------------------

class LocationScreen extends StatelessWidget {
  const LocationScreen({
    super.key,
    required this.familyId,
    required this.childId,
    required this.childName,
    required this.deviceId,
  });

  final String familyId;
  final String childId;
  final String childName;
  final String? deviceId;

  Future<void> _requestRefresh(BuildContext context) async {
    try {
      await FirebaseFunctions.instance
          .httpsCallable('requestLocationRefresh')
          .call({'familyId': familyId, 'childId': childId});
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Refresh bheja gaya — kuch seconds me nayi location aayegi.'),
          ),
        );
      }
    } on FirebaseFunctionsException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? 'Refresh failed')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final startOfDay = DateTime.now();
    final dayStart = DateTime(startOfDay.year, startOfDay.month, startOfDay.day);
    return Scaffold(
      appBar: AppBar(title: Text('$childName — Location')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (deviceId != null)
            StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .doc('devices/$deviceId')
                  .snapshots(),
              builder: (context, snapshot) {
                final data = snapshot.data?.data() ?? {};
                final last = data['lastLocation'] as Map<String, dynamic>?;
                final place = data['lastPlace'] as String?;
                final battery = data['batteryPercent'];
                if (last == null) {
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Abhi location nahi aayi. Child phone par location '
                        'permission ON karein, phir refresh dabayein.\n'
                        'No location yet. Enable location permission on '
                        'the child phone, then tap refresh.',
                      ),
                    ),
                  );
                }
                final lat = (last['lat'] as num).toDouble();
                final lng = (last['lng'] as num).toDouble();
                final accuracy = (last['accuracyMeters'] as num?)?.round();
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          place != null
                              ? '$place par hai / At $place'
                              : 'Aakhri location / Last location',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}'
                          '${accuracy != null ? ' (±${accuracy}m)' : ''}\n'
                          '${phase2TimeAgo(last['recordedAt'] as Timestamp?)}'
                          '${battery != null ? ' · Battery $battery%' : ''}',
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          children: [
                            FilledButton.icon(
                              onPressed: () => _openInMaps(context, lat, lng),
                              icon: const Icon(Icons.map_outlined),
                              label: const Text('Open in Google Maps'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _requestRefresh(context),
                              icon: const Icon(Icons.refresh_outlined),
                              label: const Text('Refresh location'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          const SizedBox(height: 16),
          const Text(
            "Aaj ka route / Today's route",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('locations/$childId/points')
                .where('recordedAt',
                    isGreaterThanOrEqualTo: Timestamp.fromDate(dayStart))
                .orderBy('recordedAt', descending: true)
                .limit(100)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = snapshot.data?.docs ?? [];
              if (docs.isEmpty) {
                return const Text(
                    'Aaj koi location point nahi / No location points today.');
              }
              return Column(
                children: [
                  for (final doc in docs)
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.place_outlined),
                      title: Text(
                        '${(doc.data()['lat'] as num).toStringAsFixed(5)}, '
                        '${(doc.data()['lng'] as num).toStringAsFixed(5)}',
                      ),
                      subtitle: Text(
                        '${_clockTime(doc.data()['recordedAt'] as Timestamp?)}'
                        ' · ${phase2TimeAgo(doc.data()['recordedAt'] as Timestamp?)}',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.map_outlined),
                        tooltip: 'Open in Google Maps',
                        onPressed: () => _openInMaps(
                          context,
                          (doc.data()['lat'] as num).toDouble(),
                          (doc.data()['lng'] as num).toDouble(),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          const Text(
            'Location har ~5 minute me update hoti hai aur 30 din baad '
            'apne aap delete ho jati hai. / Location updates about every '
            '5 minutes and auto-deletes after 30 days.',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Places (geofences)
// ---------------------------------------------------------------------------

class GeofencesScreen extends StatelessWidget {
  const GeofencesScreen({
    super.key,
    required this.familyId,
    required this.childId,
    required this.childName,
    required this.deviceId,
  });

  final String familyId;
  final String childId;
  final String childName;
  final String? deviceId;

  Future<void> _addOrEdit(
    BuildContext context, {
    String? placeId,
    Map<String, dynamic>? existing,
  }) async {
    final nameController =
        TextEditingController(text: existing?['name'] as String? ?? '');
    final latController = TextEditingController(
        text: existing != null ? '${existing['lat']}' : '');
    final lngController = TextEditingController(
        text: existing != null ? '${existing['lng']}' : '');
    var radius = (existing?['radiusMeters'] as num?)?.toDouble() ?? 200;
    var type = existing?['type'] as String? ?? 'home';

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(placeId == null
              ? 'Place add karein / Add place'
              : 'Place edit karein / Edit place'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                      labelText: 'Naam / Name (Ghar, School…)'),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final t in ['home', 'school', 'other'])
                      ChoiceChip(
                        label: Text(t == 'home'
                            ? 'Ghar / Home'
                            : t == 'school'
                                ? 'School'
                                : 'Other'),
                        selected: type == t,
                        onSelected: (_) => setState(() => type = t),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (deviceId != null)
                  OutlinedButton.icon(
                    icon: const Icon(Icons.my_location_outlined),
                    label: const Text("Bachche ki abhi ki location use karein"),
                    onPressed: () async {
                      final snap = await FirebaseFirestore.instance
                          .doc('devices/$deviceId')
                          .get();
                      final last =
                          snap.data()?['lastLocation'] as Map<String, dynamic>?;
                      if (last != null) {
                        setState(() {
                          latController.text = '${last['lat']}';
                          lngController.text = '${last['lng']}';
                        });
                      }
                    },
                  ),
                TextField(
                  controller: latController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true, signed: true),
                  decoration: const InputDecoration(labelText: 'Latitude'),
                ),
                TextField(
                  controller: lngController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true, signed: true),
                  decoration: const InputDecoration(labelText: 'Longitude'),
                ),
                const SizedBox(height: 12),
                Text('Radius: ${radius.round()} meter'),
                Slider(
                  value: radius,
                  min: 100,
                  max: 1000,
                  divisions: 18,
                  label: '${radius.round()}m',
                  onChanged: (v) => setState(() => radius = v),
                ),
                const Text(
                  'Bachcha is jagah aayega ya jayega to alert milega. '
                  'Child phone par background location "Allow all the '
                  'time" hona chahiye.',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (saved != true) return;
    final name = nameController.text.trim();
    final lat = double.tryParse(latController.text.trim());
    final lng = double.tryParse(lngController.text.trim());
    if (name.isEmpty || lat == null || lng == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Naam aur sahi latitude/longitude daalein.')),
        );
      }
      return;
    }
    final data = {
      'familyId': familyId,
      'childId': childId,
      'name': name,
      'type': type,
      'lat': lat,
      'lng': lng,
      'radiusMeters': radius.round(),
      'alertOnEnter': true,
      'alertOnExit': true,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    final collection =
        FirebaseFirestore.instance.collection('geofences/$childId/places');
    if (placeId == null) {
      await collection.add(data);
    } else {
      await collection.doc(placeId).set(data, SetOptions(merge: true));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('$childName — Places / Jagah')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addOrEdit(context),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Add place'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('geofences/$childId/places')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Abhi koi place nahi hai.\n'
                  '"Add place" se Ghar aur School add karein — bachcha '
                  'wahan aayega/jayega to alert milega.\n\n'
                  'No places yet. Add Home and School to get '
                  'arrival/departure alerts.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final doc in docs)
                Card(
                  child: ListTile(
                    leading: Icon(
                      doc.data()['type'] == 'school'
                          ? Icons.school_outlined
                          : doc.data()['type'] == 'home'
                              ? Icons.home_outlined
                              : Icons.place_outlined,
                    ),
                    title: Text(doc.data()['name'] as String? ?? 'Place'),
                    subtitle: Text(
                      '${(doc.data()['lat'] as num).toStringAsFixed(5)}, '
                      '${(doc.data()['lng'] as num).toStringAsFixed(5)}'
                      ' · ${doc.data()['radiusMeters']}m',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.map_outlined),
                          tooltip: 'Open in Google Maps',
                          onPressed: () => _openInMaps(
                            context,
                            (doc.data()['lat'] as num).toDouble(),
                            (doc.data()['lng'] as num).toDouble(),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _addOrEdit(context,
                              placeId: doc.id, existing: doc.data()),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => doc.reference.delete(),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 80),
            ],
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Alerts with filters
// ---------------------------------------------------------------------------

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key, required this.familyId});

  final String familyId;

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  String _filter = 'all';

  static const _filters = <String, List<String>>{
    'all': [],
    'geofence': ['geofence_enter', 'geofence_exit'],
    'sos': ['sos'],
    'apps': ['new_app', 'app_removed'],
    'permissions': ['permission_off'],
    'battery': ['low_battery'],
  };

  static const _labels = <String, String>{
    'all': 'All',
    'geofence': 'Places',
    'sos': 'SOS',
    'apps': 'Apps',
    'permissions': 'Permissions',
    'battery': 'Battery',
  };

  IconData _iconFor(String type) {
    switch (type) {
      case 'sos':
        return Icons.sos_outlined;
      case 'geofence_enter':
        return Icons.login_outlined;
      case 'geofence_exit':
        return Icons.logout_outlined;
      case 'new_app':
        return Icons.install_mobile_outlined;
      case 'app_removed':
        return Icons.delete_outline;
      case 'permission_off':
        return Icons.gpp_bad_outlined;
      case 'low_battery':
        return Icons.battery_alert_outlined;
      default:
        return Icons.notifications_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Alerts')),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                for (final key in _filters.keys)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(_labels[key]!),
                      selected: _filter == key,
                      onSelected: (_) => setState(() => _filter = key),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('alerts/${widget.familyId}/items')
                  .orderBy('createdAt', descending: true)
                  .limit(100)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final types = _filters[_filter]!;
                final docs = (snapshot.data?.docs ?? []).where((doc) {
                  if (types.isEmpty) return true;
                  return types.contains(doc.data()['type']);
                }).toList();
                if (docs.isEmpty) {
                  return const Center(
                    child: Text('Is filter me koi alert nahi / No alerts here.'),
                  );
                }
                return ListView.builder(
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data();
                    final type = data['type'] as String? ?? 'info';
                    final isSos = type == 'sos';
                    return Card(
                      color: isSos
                          ? Theme.of(context).colorScheme.errorContainer
                          : null,
                      margin:
                          const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      child: ListTile(
                        leading: Icon(
                          _iconFor(type),
                          color: isSos
                              ? Theme.of(context).colorScheme.error
                              : null,
                        ),
                        title: Text(
                          data['message'] as String? ?? 'Alert',
                          style: TextStyle(
                            fontWeight:
                                isSos ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        subtitle: Text(
                            phase2TimeAgo(data['createdAt'] as Timestamp?)),
                        trailing: (data['lat'] != null && data['lng'] != null)
                            ? IconButton(
                                icon: const Icon(Icons.map_outlined),
                                tooltip: 'Open in Google Maps',
                                onPressed: () => _openInMaps(
                                  context,
                                  (data['lat'] as num).toDouble(),
                                  (data['lng'] as num).toDouble(),
                                ),
                              )
                            : null,
                        onTap: () {
                          if (data['read'] != true) {
                            docs[index].reference.update({'read': true});
                          }
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Weekly report
// ---------------------------------------------------------------------------

class WeeklyReportScreen extends StatelessWidget {
  const WeeklyReportScreen({
    super.key,
    required this.familyId,
    required this.childId,
    required this.childName,
  });

  final String familyId;
  final String childId;
  final String childName;

  String _dateKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  /// Prefer the server weeklyReports doc; fall back to computing from the
  /// last 7 days of usageDaily docs on the client.
  Future<Map<String, dynamic>> _load() async {
    final now = DateTime.now();
    // Server doc id: {childId}_{weekStart} where weekStart is 7 days before
    // the Monday run; try the last few candidate Mondays.
    for (var back = 0; back < 14; back++) {
      final candidate = now.subtract(Duration(days: back));
      if (candidate.weekday != DateTime.monday) continue;
      final weekStart = _dateKey(candidate.subtract(const Duration(days: 7)));
      final snap = await FirebaseFirestore.instance
          .doc('weeklyReports/${childId}_$weekStart')
          .get();
      if (snap.exists && snap.data() != null) {
        return {...snap.data()!, 'source': 'server'};
      }
    }

    var total = 0;
    var activeDays = 0;
    final appTotals = <String, int>{};
    final daily = <Map<String, dynamic>>[];
    for (var i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final key = _dateKey(date);
      final snap =
          await FirebaseFirestore.instance.doc('usageDaily/${childId}_$key').get();
      final data = snap.data();
      final minutes = (data?['totalMinutes'] as num?)?.toInt() ?? 0;
      total += minutes;
      if (minutes > 0) activeDays++;
      daily.add({'date': key, 'totalMinutes': minutes});
      final apps = (data?['apps'] as Map<String, dynamic>?) ?? {};
      apps.forEach((pkg, value) {
        appTotals[pkg] = (appTotals[pkg] ?? 0) + (value as num).toInt();
      });
    }
    final topApps = appTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return {
      'source': 'client',
      'totalMinutes': total,
      'dailyAverageMinutes': (total / 7).round(),
      'activeDays': activeDays,
      'daily': daily,
      'topApps': [
        for (final e in topApps.take(5))
          {'packageName': e.key, 'minutes': e.value}
      ],
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('$childName — Weekly Report')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _load(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Report load nahi hui: ${snapshot.error}'));
          }
          final report = snapshot.data ?? {};
          final total = (report['totalMinutes'] as num?)?.toInt() ?? 0;
          final average =
              (report['dailyAverageMinutes'] as num?)?.toInt() ?? 0;
          final topApps = (report['topApps'] as List?) ?? [];
          final daily = (report['daily'] as List?) ?? [];
          if (total == 0 && topApps.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Abhi report ke liye data nahi hai.\n'
                  'Bachche ka phone pair hone ke baad kuch din ka usage '
                  'aane par yahan weekly report dikhegi.\n\n'
                  'No usage data yet for a weekly report.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Is hafte ka screen time / Screen time this week',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        phase2FormatMinutes(total),
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      Text(
                        'Roz average / Daily average: '
                        '${phase2FormatMinutes(average)}',
                      ),
                      if (report['weekStart'] != null)
                        Text('${report['weekStart']} — ${report['weekEnd']}'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Sabse zyada use hue apps / Top apps',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (topApps.isEmpty)
                const Text('—')
              else
                for (final app in topApps)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.apps_outlined),
                    title: Text(
                        '${(app as Map)['packageName']}'.split('.').last),
                    subtitle: Text('${app['packageName']}'),
                    trailing: Text(phase2FormatMinutes(
                        (app['minutes'] as num).toInt())),
                  ),
              if (daily.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  'Roz ka usage / Daily usage',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                for (final day in daily)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.calendar_today_outlined),
                    title: Text('${(day as Map)['date']}'),
                    trailing: Text(phase2FormatMinutes(
                        (day['totalMinutes'] as num).toInt())),
                  ),
              ],
              const SizedBox(height: 12),
              const Text(
                'Har Monday subah 8 baje weekly report apne aap banti hai '
                'aur notification aata hai. / A fresh report is generated '
                'every Monday at 8am.',
                style: TextStyle(color: Colors.grey),
              ),
            ],
          );
        },
      ),
    );
  }
}
