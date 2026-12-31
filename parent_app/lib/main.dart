import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import 'phase2_screens.dart';
import 'phase3_screens.dart';

/// Family Safety — parent app.
///
/// Phase 1: email/password login, family + child profiles, 6-digit pairing
/// code (Cloud Function), live Firestore dashboard (screen time, top apps,
/// battery, last location, permission health, alerts) and validated policy
/// writes (app limits, blocked/always-allowed, downtime, instant block)
/// through the setPolicy Cloud Function.
/// Phase 2 (phase2_screens.dart): live location + today's route, home/school
/// places, filterable alerts, weekly report.
/// Phase 3 (phase3_screens.dart): onboarding/transparency, child-phone OEM
/// setup help, pilot feedback. Version 0.3.0 pilot.
///
/// If Firebase is not configured yet (no google-services.json), the app
/// shows a setup-needed screen instead of crashing. See
/// docs/FIREBASE_SETUP.md in the repo root.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var firebaseReady = true;
  try {
    await Firebase.initializeApp();
  } catch (_) {
    firebaseReady = false;
  }
  runApp(FamilySafetyParentApp(firebaseReady: firebaseReady));
}

class FamilySafetyParentApp extends StatelessWidget {
  const FamilySafetyParentApp({super.key, required this.firebaseReady});

  final bool firebaseReady;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Family Safety',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: firebaseReady ? const AuthGate() : const SetupNeededScreen(),
    );
  }
}

class SetupNeededScreen extends StatelessWidget {
  const SetupNeededScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Family Safety')),
      body: const Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.settings_outlined, size: 48),
            SizedBox(height: 16),
            Text(
              'Firebase setup needed / Firebase setup baki hai',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 12),
            Text(
              'This build has no Firebase configuration yet. Create the '
              'Firebase project, add this Android app '
              '(com.geniusapk.familysafety.parent), place '
              'google-services.json in android/app/, then rebuild.\n\n'
              'Full steps: docs/FIREBASE_SETUP.md in the GitHub repo.',
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Auth
// ---------------------------------------------------------------------------

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final user = snapshot.data;
        if (user == null) return const LoginScreen();
        return FamilyGate(user: user);
      },
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSignup = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;
      if (_isSignup) {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      }
    } on FirebaseAuthException catch (e) {
      setState(() => _error = e.message ?? 'Login failed. Try again.');
    } catch (_) {
      setState(() => _error = 'Something went wrong. Check internet and retry.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Family Safety')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isSignup
                  ? 'Create parent account / Account banayein'
                  : 'Parent login / Login karein',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Password',
                border: OutlineInputBorder(),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(_busy
                  ? 'Please wait…'
                  : (_isSignup ? 'Sign up' : 'Login')),
            ),
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const OnboardingScreen(),
                ),
              ),
              child: const Text(
                'Pehle samjhein ye app kya karta hai / How it works',
              ),
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() => _isSignup = !_isSignup),
              child: Text(_isSignup
                  ? 'Already have an account? Login'
                  : 'New parent? Create account'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Family gate: create family on first login, then dashboard
// ---------------------------------------------------------------------------

class FamilyGate extends StatelessWidget {
  const FamilyGate({super.key, required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    final families = FirebaseFirestore.instance
        .collection('families')
        .where('ownerUid', isEqualTo: user.uid)
        .limit(1);
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: families.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(child: Text('Error: ${snapshot.error}')),
          );
        }
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) return CreateFamilyScreen(user: user);
        return DashboardScreen(familyId: docs.first.id);
      },
    );
  }
}

class CreateFamilyScreen extends StatefulWidget {
  const CreateFamilyScreen({super.key, required this.user});

  final User user;

  @override
  State<CreateFamilyScreen> createState() => _CreateFamilyScreenState();
}

class _CreateFamilyScreenState extends State<CreateFamilyScreen> {
  final _nameController = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    setState(() => _busy = true);
    try {
      await FirebaseFirestore.instance.collection('families').add({
        'ownerUid': widget.user.uid,
        'name': _nameController.text.trim().isEmpty
            ? 'My Family'
            : _nameController.text.trim(),
        'plan': 'free',
        'parentFcmTokens': <String>[],
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Family create failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Family Safety')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Create your family / Apni family banayein',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Family name (e.g. Sharma Family)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _busy ? null : _create,
              child: const Text('Create family'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Dashboard
// ---------------------------------------------------------------------------

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.familyId});

  final String familyId;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    _registerFcmToken();
  }

  /// Store this phone's FCM token so alert pushes reach the parent.
  Future<void> _registerFcmToken() async {
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
      final token = await messaging.getToken();
      if (token != null) {
        await FirebaseFirestore.instance
            .doc('families/${widget.familyId}')
            .update({
          'parentFcmTokens': FieldValue.arrayUnion([token]),
        });
      }
    } catch (_) {
      // Alerts still show in-app; push registration is best-effort.
    }
  }

  Future<void> _addChild() async {
    final nameController = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add child / Bachcha add karein'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(labelText: "Child's name"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, nameController.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    await FirebaseFirestore.instance
        .collection('families/${widget.familyId}/children')
        .add({
      'name': name,
      'ageBand': '10-16',
      'pairedDeviceId': null,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final children = FirebaseFirestore.instance
        .collection('families/${widget.familyId}/children')
        .orderBy('createdAt');
    return Scaffold(
      appBar: AppBar(
        title: const Text('Family Safety'),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            tooltip: 'Child phone setup help',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const OemHelpScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.rate_review_outlined),
            tooltip: 'Pilot feedback',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => FeedbackScreen(familyId: widget.familyId),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout_outlined),
            tooltip: 'Logout',
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addChild,
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('Add child'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: children.snapshots(),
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
                  'No child profile yet.\n'
                  'Tap "Add child", then pair their phone with a 6-digit code.\n\n'
                  'Abhi koi child profile nahi hai. "Add child" dabayein.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final doc in docs) ...[
                ChildCard(
                  familyId: widget.familyId,
                  childId: doc.id,
                  childData: doc.data(),
                ),
                const SizedBox(height: 16),
              ],
              AlertsCard(familyId: widget.familyId),
              const SizedBox(height: 80),
            ],
          );
        },
      ),
    );
  }
}

String _todayKey() {
  final now = DateTime.now();
  final month = now.month.toString().padLeft(2, '0');
  final day = now.day.toString().padLeft(2, '0');
  return '${now.year}-$month-$day';
}

String _formatMinutes(int minutes) {
  if (minutes < 60) return '${minutes}m';
  return '${minutes ~/ 60}h ${minutes % 60}m';
}

String _timeAgo(Timestamp? timestamp) {
  if (timestamp == null) return 'never';
  final diff = DateTime.now().difference(timestamp.toDate());
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  return '${diff.inDays}d ago';
}

class ChildCard extends StatelessWidget {
  const ChildCard({
    super.key,
    required this.familyId,
    required this.childId,
    required this.childData,
  });

  final String familyId;
  final String childId;
  final Map<String, dynamic> childData;

  @override
  Widget build(BuildContext context) {
    final name = (childData['name'] as String?) ?? 'Child';
    final deviceId = childData['pairedDeviceId'] as String?;
    final usageDoc = FirebaseFirestore.instance
        .doc('usageDaily/${childId}_${_todayKey()}');
    final policyDoc = FirebaseFirestore.instance.doc('policies/$childId');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            if (deviceId == null) ...[
              const Text(
                'Phone not paired yet / Phone abhi pair nahi hua.\n'
                'Generate a code and enter it in the child app.',
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => _showPairingCode(context),
                icon: const Icon(Icons.pin_outlined),
                label: const Text('Pair phone / Phone pair karein'),
              ),
            ] else ...[
              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: usageDoc.snapshots(),
                builder: (context, snapshot) {
                  final data = snapshot.data?.data();
                  if (data == null) {
                    return _row(Icons.timer_outlined,
                        'Screen time: no data yet today');
                  }
                  final total = (data['totalMinutes'] as num?)?.toInt() ?? 0;
                  final apps = (data['apps'] as Map<String, dynamic>?) ?? {};
                  final sorted = apps.entries.toList()
                    ..sort((a, b) =>
                        (b.value as num).compareTo(a.value as num));
                  final topApps = sorted
                      .take(3)
                      .map((e) =>
                          '${e.key.split('.').last} ${_formatMinutes((e.value as num).toInt())}')
                      .join(' · ');
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _row(Icons.timer_outlined,
                          'Screen time today: ${_formatMinutes(total)}'),
                      _row(Icons.apps_outlined,
                          topApps.isEmpty ? 'Top apps: —' : 'Top apps: $topApps'),
                    ],
                  );
                },
              ),
              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .doc('devices/$deviceId')
                    .snapshots(),
                builder: (context, snapshot) {
                  final data = snapshot.data?.data();
                  if (data == null) {
                    return _row(Icons.phone_android_outlined,
                        'Device: waiting for first sync');
                  }
                  final battery = data['batteryPercent'];
                  final health =
                      (data['permissionHealth'] as Map<String, dynamic>?) ?? {};
                  final offPermissions = health.entries
                      .where((e) => e.value != true)
                      .map((e) => e.key)
                      .toList();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _row(
                        Icons.battery_std_outlined,
                        battery == null
                            ? 'Battery: —'
                            : 'Battery $battery% · seen ${_timeAgo(data['lastSeenAt'] as Timestamp?)}',
                      ),
                      _row(
                        Icons.verified_user_outlined,
                        offPermissions.isEmpty
                            ? 'All permissions ON'
                            : 'Permissions OFF: ${offPermissions.join(', ')}',
                      ),
                    ],
                  );
                },
              ),
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('locations/$childId/points')
                    .orderBy('recordedAt', descending: true)
                    .limit(1)
                    .snapshots(),
                builder: (context, snapshot) {
                  final docs = snapshot.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return _row(Icons.location_on_outlined,
                        'Location: no data yet / abhi nahi aayi');
                  }
                  final point = docs.first.data();
                  return _row(
                    Icons.location_on_outlined,
                    'Last location: ${point['lat']}, ${point['lng']} '
                    '(${_timeAgo(point['recordedAt'] as Timestamp?)})',
                  );
                },
              ),
              const SizedBox(height: 12),
              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: policyDoc.snapshots(),
                builder: (context, snapshot) {
                  final policy = snapshot.data?.data() ?? {};
                  final instantBlock = policy['instantBlock'] == true;
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AppLimitsScreen(
                              familyId: familyId,
                              childId: childId,
                              childName: name,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.hourglass_bottom_outlined),
                        label: const Text('App Limits'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DowntimeScreen(
                              familyId: familyId,
                              childId: childId,
                              childName: name,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.bedtime_outlined),
                        label: const Text('Downtime'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => LocationScreen(
                              familyId: familyId,
                              childId: childId,
                              childName: name,
                              deviceId: deviceId,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.location_on_outlined),
                        label: const Text('Location'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => GeofencesScreen(
                              familyId: familyId,
                              childId: childId,
                              childName: name,
                              deviceId: deviceId,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.home_work_outlined),
                        label: const Text('Places'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => WeeklyReportScreen(
                              familyId: familyId,
                              childId: childId,
                              childName: name,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.summarize_outlined),
                        label: const Text('Weekly Report'),
                      ),
                      FilledButton.icon(
                        onPressed: () =>
                            _toggleInstantBlock(context, !instantBlock),
                        icon: const Icon(Icons.block_outlined),
                        label: Text(instantBlock
                            ? 'Unblock now'
                            : 'Instant Block'),
                      ),
                    ],
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  Future<void> _showPairingCode(BuildContext context) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('Generating code…'),
          ],
        ),
      ),
    );
    try {
      final result = await FirebaseFunctions.instance
          .httpsCallable('createPairingCode')
          .call<Map<String, dynamic>>({
        'familyId': familyId,
        'childId': childId,
      });
      final code = result.data['code'] as String;
      if (!context.mounted) return;
      Navigator.pop(context);
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Pairing code / Pairing code'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                code,
                style: const TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 6,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Child ke phone me Family Safety app kholkar ye code '
                '10 minute ke andar daalein.\n'
                'Enter this code in the child app within 10 minutes.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ],
        ),
      );
    } on FirebaseFunctionsException catch (e) {
      if (!context.mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Could not create pairing code')),
      );
    }
  }

  Future<void> _toggleInstantBlock(BuildContext context, bool block) async {
    try {
      await FirebaseFunctions.instance.httpsCallable('setPolicy').call({
        'familyId': familyId,
        'childId': childId,
        'instantBlock': block,
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(block
                ? 'Instant Block ON — phone locked except calls'
                : 'Instant Block OFF'),
          ),
        );
      }
    } on FirebaseFunctionsException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? 'Policy update failed')),
        );
      }
    }
  }
}

class AlertsCard extends StatelessWidget {
  const AlertsCard({super.key, required this.familyId});

  final String familyId;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recent alerts',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AlertsScreen(familyId: familyId),
                    ),
                  ),
                  child: const Text('Sab dekhein / View all'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('alerts/$familyId/items')
                  .orderBy('createdAt', descending: true)
                  .limit(10)
                  .snapshots(),
              builder: (context, snapshot) {
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Text('No alerts yet / Abhi koi alert nahi.');
                }
                return Column(
                  children: [
                    for (final doc in docs)
                      ListTile(
                        dense: true,
                        tileColor: doc.data()['type'] == 'sos'
                            ? Theme.of(context).colorScheme.errorContainer
                            : null,
                        leading: Icon(
                          doc.data()['type'] == 'sos'
                              ? Icons.sos_outlined
                              : Icons.notifications_outlined,
                          color: doc.data()['type'] == 'sos'
                              ? Theme.of(context).colorScheme.error
                              : null,
                        ),
                        title: Text(
                          (doc.data()['message'] as String?) ?? 'Alert',
                          style: TextStyle(
                            fontWeight: doc.data()['type'] == 'sos'
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        subtitle: Text(
                            _timeAgo(doc.data()['createdAt'] as Timestamp?)),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// App limits / blocked / always-allowed
// ---------------------------------------------------------------------------

class AppLimitsScreen extends StatefulWidget {
  const AppLimitsScreen({
    super.key,
    required this.familyId,
    required this.childId,
    required this.childName,
  });

  final String familyId;
  final String childId;
  final String childName;

  @override
  State<AppLimitsScreen> createState() => _AppLimitsScreenState();
}

class _AppLimitsScreenState extends State<AppLimitsScreen> {
  Map<String, int> _limits = {};
  Set<String> _blocked = {};
  Set<String> _alwaysAllowed = {};
  Map<String, int> _usageToday = {};
  bool _loaded = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final policySnap = await FirebaseFirestore.instance
        .doc('policies/${widget.childId}')
        .get();
    final policy = policySnap.data() ?? {};
    final usageSnap = await FirebaseFirestore.instance
        .doc('usageDaily/${widget.childId}_${_todayKey()}')
        .get();
    final usageApps =
        (usageSnap.data()?['apps'] as Map<String, dynamic>?) ?? {};
    if (!mounted) return;
    setState(() {
      _limits = ((policy['appLimitsMinutes'] as Map<String, dynamic>?) ?? {})
          .map((k, v) => MapEntry(k, (v as num).toInt()));
      _blocked =
          ((policy['blockedApps'] as List<dynamic>?) ?? []).cast<String>().toSet();
      _alwaysAllowed = ((policy['alwaysAllowedApps'] as List<dynamic>?) ?? [])
          .cast<String>()
          .toSet();
      _usageToday =
          usageApps.map((k, v) => MapEntry(k, (v as num).toInt()));
      _loaded = true;
    });
  }

  List<String> get _knownPackages {
    final packages = <String>{
      ..._usageToday.keys,
      ..._limits.keys,
      ..._blocked,
      ..._alwaysAllowed,
    }.toList()
      ..sort();
    return packages;
  }

  Future<void> _addPackage() async {
    final controller = TextEditingController();
    final pkg = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add app by package name'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'e.g. com.google.android.youtube',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (pkg != null && pkg.isNotEmpty) {
      setState(() => _limits.putIfAbsent(pkg, () => 60));
    }
  }

  Future<void> _editLimit(String pkg) async {
    final controller =
        TextEditingController(text: '${_limits[pkg] ?? 60}');
    final minutes = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Daily limit — ${pkg.split('.').last}'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Minutes per day / Roz ke minutes',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, int.tryParse(controller.text.trim())),
            child: const Text('Set'),
          ),
        ],
      ),
    );
    if (minutes != null && minutes >= 0 && minutes <= 1440) {
      setState(() => _limits[pkg] = minutes);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await FirebaseFunctions.instance.httpsCallable('setPolicy').call({
        'familyId': widget.familyId,
        'childId': widget.childId,
        'appLimitsMinutes': _limits,
        'blockedApps': _blocked.toList(),
        'alwaysAllowedApps': _alwaysAllowed.toList(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Saved / Save ho gaya')),
        );
        Navigator.pop(context);
      }
    } on FirebaseFunctionsException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? 'Save failed')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('App Limits — ${widget.childName}')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _saving ? null : _save,
        icon: const Icon(Icons.save_outlined),
        label: Text(_saving ? 'Saving…' : 'Save'),
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'Apps used today appear here automatically. '
                  'Set a daily limit, block fully, or always allow.\n'
                  'Aaj use hue apps yahan apne aap aayenge.',
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _addPackage,
                  icon: const Icon(Icons.add_outlined),
                  label: const Text('Add app manually'),
                ),
                const SizedBox(height: 12),
                if (_knownPackages.isEmpty)
                  const Text(
                    'No app data yet. Once the child phone syncs usage, '
                    'apps will show here.',
                  ),
                for (final pkg in _knownPackages)
                  Card(
                    child: ListTile(
                      title: Text(pkg.split('.').last),
                      subtitle: Text(
                        '$pkg\n'
                        'Used today: ${_formatMinutes(_usageToday[pkg] ?? 0)}'
                        '${_limits.containsKey(pkg) ? ' · Limit: ${_formatMinutes(_limits[pkg]!)}' : ''}'
                        '${_blocked.contains(pkg) ? ' · BLOCKED' : ''}'
                        '${_alwaysAllowed.contains(pkg) ? ' · ALWAYS ALLOWED' : ''}',
                      ),
                      isThreeLine: true,
                      trailing: PopupMenuButton<String>(
                        onSelected: (action) {
                          setState(() {
                            switch (action) {
                              case 'limit':
                                _editLimit(pkg);
                                break;
                              case 'block':
                                _blocked.contains(pkg)
                                    ? _blocked.remove(pkg)
                                    : _blocked.add(pkg);
                                break;
                              case 'allow':
                                _alwaysAllowed.contains(pkg)
                                    ? _alwaysAllowed.remove(pkg)
                                    : _alwaysAllowed.add(pkg);
                                break;
                              case 'clear':
                                _limits.remove(pkg);
                                _blocked.remove(pkg);
                                _alwaysAllowed.remove(pkg);
                                break;
                            }
                          });
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                              value: 'limit', child: Text('Set daily limit')),
                          PopupMenuItem(
                              value: 'block', child: Text('Block / unblock')),
                          PopupMenuItem(
                              value: 'allow',
                              child: Text('Always allow / remove')),
                          PopupMenuItem(
                              value: 'clear', child: Text('Clear rules')),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 80),
              ],
            ),
    );
  }
}

// ---------------------------------------------------------------------------
// Downtime schedules
// ---------------------------------------------------------------------------

class DowntimeScreen extends StatefulWidget {
  const DowntimeScreen({
    super.key,
    required this.familyId,
    required this.childId,
    required this.childName,
  });

  final String familyId;
  final String childId;
  final String childName;

  @override
  State<DowntimeScreen> createState() => _DowntimeScreenState();
}

class _DowntimeScreenState extends State<DowntimeScreen> {
  List<Map<String, dynamic>> _windows = [];
  bool _loaded = false;
  bool _saving = false;

  static const _dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final snap = await FirebaseFirestore.instance
        .doc('policies/${widget.childId}')
        .get();
    final downtime = (snap.data()?['downtime'] as List<dynamic>?) ?? [];
    if (!mounted) return;
    setState(() {
      _windows = downtime
          .map((w) => Map<String, dynamic>.from(w as Map))
          .toList();
      _loaded = true;
    });
  }

  String _formatMinuteOfDay(int minute) {
    final hour = minute ~/ 60;
    final min = (minute % 60).toString().padLeft(2, '0');
    final suffix = hour >= 12 ? 'PM' : 'AM';
    final hour12 = hour % 12 == 0 ? 12 : hour % 12;
    return '$hour12:$min $suffix';
  }

  Future<void> _addWindow() async {
    final nameController = TextEditingController(text: 'Study time');
    var start = const TimeOfDay(hour: 17, minute: 0);
    var end = const TimeOfDay(hour: 19, minute: 0);
    final selectedDays = <int>{1, 2, 3, 4, 5};

    final added = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add downtime / Downtime add karein'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Name (Study time / School / Bedtime)',
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 6,
                  children: [
                    for (var day = 1; day <= 7; day++)
                      FilterChip(
                        label: Text(_dayNames[day - 1]),
                        selected: selectedDays.contains(day),
                        onSelected: (selected) => setDialogState(() {
                          selected
                              ? selectedDays.add(day)
                              : selectedDays.remove(day);
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: start,
                          );
                          if (picked != null) {
                            setDialogState(() => start = picked);
                          }
                        },
                        child: Text('Start ${start.format(context)}'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: end,
                          );
                          if (picked != null) {
                            setDialogState(() => end = picked);
                          }
                        },
                        child: Text('End ${end.format(context)}'),
                      ),
                    ),
                  ],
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
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );

    if (added == true && selectedDays.isNotEmpty) {
      setState(() {
        _windows.add({
          'name': nameController.text.trim().isEmpty
              ? 'Downtime'
              : nameController.text.trim(),
          'daysOfWeek': selectedDays.toList()..sort(),
          'startMinuteOfDay': start.hour * 60 + start.minute,
          'endMinuteOfDay': end.hour * 60 + end.minute,
        });
      });
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await FirebaseFunctions.instance.httpsCallable('setPolicy').call({
        'familyId': widget.familyId,
        'childId': widget.childId,
        'downtime': _windows,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Saved / Save ho gaya')),
        );
        Navigator.pop(context);
      }
    } on FirebaseFunctionsException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? 'Save failed')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Downtime — ${widget.childName}')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _saving ? null : _save,
        icon: const Icon(Icons.save_outlined),
        label: Text(_saving ? 'Saving…' : 'Save'),
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'During downtime only calls and always-allowed apps work.\n'
                  'Downtime me sirf calls aur always-allowed apps chalenge.',
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _addWindow,
                  icon: const Icon(Icons.add_outlined),
                  label: const Text('Add downtime window'),
                ),
                const SizedBox(height: 12),
                if (_windows.isEmpty)
                  const Text('No downtime set yet / Abhi downtime set nahi hai.'),
                for (var i = 0; i < _windows.length; i++)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.bedtime_outlined),
                      title: Text(_windows[i]['name'] as String? ?? 'Downtime'),
                      subtitle: Text(
                        '${((_windows[i]['daysOfWeek'] as List<dynamic>?) ?? []).map((d) => _dayNames[(d as num).toInt() - 1]).join(', ')}'
                        ' · ${_formatMinuteOfDay((_windows[i]['startMinuteOfDay'] as num).toInt())}'
                        ' – ${_formatMinuteOfDay((_windows[i]['endMinuteOfDay'] as num).toInt())}',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () =>
                            setState(() => _windows.removeAt(i)),
                      ),
                    ),
                  ),
                const SizedBox(height: 80),
              ],
            ),
    );
  }
}
