import 'package:flutter/material.dart';

void main() {
  runApp(const FamilySafetyParentApp());
}

class FamilySafetyParentApp extends StatelessWidget {
  const FamilySafetyParentApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Family Safety',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const DashboardScreen(),
    );
  }
}

/// Phase 0 dashboard with sample data.
/// Phase 1 replaces this with Firestore streams per child.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Family Safety')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          _ChildCard(
            name: 'Child',
            screenTime: '2h 15m today',
            topApp: 'YouTube · 55m',
            location: 'Home area · 10 min ago',
            battery: 'Battery 68%',
            permissionHealth: 'All permissions ON',
          ),
          SizedBox(height: 16),
          _ActionGrid(),
          SizedBox(height: 16),
          _AlertsCard(),
        ],
      ),
    );
  }
}

class _ChildCard extends StatelessWidget {
  const _ChildCard({
    required this.name,
    required this.screenTime,
    required this.topApp,
    required this.location,
    required this.battery,
    required this.permissionHealth,
  });

  final String name;
  final String screenTime;
  final String topApp;
  final String location;
  final String battery;
  final String permissionHealth;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            _row(Icons.timer_outlined, screenTime),
            _row(Icons.apps_outlined, topApp),
            _row(Icons.location_on_outlined, location),
            _row(Icons.battery_std_outlined, battery),
            _row(Icons.verified_user_outlined, permissionHealth),
          ],
        ),
      ),
    );
  }

  Widget _row(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [Icon(icon, size: 20), const SizedBox(width: 12), Text(text)]),
    );
  }
}

class _ActionGrid extends StatelessWidget {
  const _ActionGrid();

  @override
  Widget build(BuildContext context) {
    final actions = <(IconData, String)>[
      (Icons.hourglass_bottom_outlined, 'App Limits'),
      (Icons.bedtime_outlined, 'Downtime'),
      (Icons.block_outlined, 'Instant Block'),
      (Icons.map_outlined, 'Live Location'),
      (Icons.fence_outlined, 'Geofences'),
      (Icons.video_call_outlined, 'Live Check-In'),
    ];
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      children: [
        for (final (icon, label) in actions)
          Card(
            child: InkWell(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$label — coming in Phase 1/2')),
                );
              },
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 28),
                  const SizedBox(height: 8),
                  Text(label, textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _AlertsCard extends StatelessWidget {
  const _AlertsCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Recent alerts', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            ListTile(
              leading: Icon(Icons.school_outlined),
              title: Text('Reached School geofence'),
              subtitle: Text('Today, 8:02 AM'),
            ),
            ListTile(
              leading: Icon(Icons.new_releases_outlined),
              title: Text('New app installed'),
              subtitle: Text('Yesterday, 7:40 PM'),
            ),
          ],
        ),
      ),
    );
  }
}
