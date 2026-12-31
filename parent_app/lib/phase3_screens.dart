import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// Phase 3 — pilot + Play readiness screens for the parent app:
/// first-run explanation, child-phone setup help (OEM guides) and a
/// pilot feedback form. Transparency is the product: the child always
/// sees the app, a persistent notification, and a disclosure screen.

/// TODO(Aakib): host docs/PRIVACY_POLICY.md at a public URL and paste it
/// here before Play submission. Until then the onboarding screen shows
/// the in-app summary instead of opening a dead link.
const String privacyPolicyUrl = ''; // e.g. 'https://example.com/privacy'
const String appVersionLabel = '0.3.0 (pilot)';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Family Safety kaise kaam karta hai')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: const [
          Text(
            'How Family Safety works / Ye app kaise kaam karta hai',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 16),
          Text(
            '1. Aap parent app me account banate hain aur bachche ka '
            'profile add karte hain.\n'
            '2. Bachche ke phone me Family Safety Child app lagta hai. '
            'Pehle bachche ko saaf-saaf bataya jata hai ki aap kya dekh '
            'sakte hain — uske "Samajh gaya" dabane ke baad hi setup '
            'aage badhta hai.\n'
            '3. 6-digit code se dono phone jud jate hain.\n'
            '4. Aap app limits, study downtime, ghar/school alerts aur '
            'location dekh sakte hain.',
          ),
          SizedBox(height: 20),
          Text(
            'Bachcha kya dekhta hai / What your child sees',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            '• App ka icon hamesha dikhta hai, chhupa nahi hota\n'
            '• Hamesha ek notification rehti hai ki protection ON hai\n'
            '• "Parent kya dekh sakta hai" screen kabhi bhi khul sakti hai\n'
            '• Limit khatm hone par dostana block screen aati hai\n'
            '• SOS button se bachcha khud madad maang sakta hai',
          ),
          SizedBox(height: 20),
          Text(
            'Hamara vaada / Our transparency promise',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            'Hum messages, chats, calls, photos, passwords ya OTP kabhi '
            'nahi padhte. Koi hidden mode nahi hai. Bachche ka data '
            'becha nahi jata aur bachcho ko ads nahi dikhaye jate. '
            'Location history 30 din baad auto-delete ho jati hai.\n\n'
            'We never read messages, chats, calls, photos, passwords or '
            'OTPs. There is no hidden mode. Child data is never sold and '
            'children never see ads. Location history auto-deletes '
            'after 30 days.',
          ),
          SizedBox(height: 20),
          Text(
            privacyPolicyUrl.isEmpty
                ? 'Privacy policy: pilot ke dauran docs/PRIVACY_POLICY.md '
                    'repo me hai; public link Play launch se pehle yahan '
                    'aayega.'
                : 'Privacy policy: $privacyPolicyUrl',
          ),
          SizedBox(height: 12),
          Text('Version $appVersionLabel'),
        ],
      ),
    );
  }
}

/// Brand setup guides, mirrored from docs/OEM_GUIDES.md and the child
/// app's in-app guide, so a parent can walk the child phone through it.
const Map<String, List<String>> oemGuides = {
  'Xiaomi / Redmi / Poco': [
    'Child phone: Settings → Apps → Family Safety Child → Autostart ON',
    'Battery saver → No restrictions',
    'Recent apps me app ko Lock karo',
    'Location → Allow all the time',
  ],
  'Samsung': [
    'Settings → Apps → Family Safety Child → Battery → Unrestricted',
    'Battery → Background usage limits → Never sleeping apps me add karo',
    'Recents me app icon → Keep open',
    'Location → Allow all the time',
  ],
  'Oppo / Realme / OnePlus': [
    'Settings → Apps → Family Safety Child → Battery → Allow background activity ON',
    'Auto launch / Startup manager me app ON karo',
    'Recent apps me app ko Lock karo',
    'Location → Allow all the time',
  ],
  'Vivo / iQOO': [
    'Settings → Battery → Background power management me app Allow karo',
    'iManager → Autostart manager me app ON karo',
    'Recent apps me app ko Lock karo',
    'Location → Allow all the time',
  ],
  'Pixel / other Android': [
    'Settings → Apps → Family Safety Child → App battery usage → Unrestricted',
    'Autostart option ho to ON karo, Recents me Lock karo',
    'Location → Allow all the time',
  ],
};

class OemHelpScreen extends StatelessWidget {
  const OemHelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Child phone setup help')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Kuch phones (khaas kar Xiaomi, Oppo, Vivo, Realme) '
            'background apps ko band kar dete hain, jis se limits aur '
            'location alerts ruk sakte hain. Bachche ke phone par ye '
            'steps ek baar kar dein.\n\n'
            'Some phones kill background apps, which stops limits and '
            'location alerts. Do these steps once on the child phone.',
          ),
          const SizedBox(height: 16),
          for (final entry in oemGuides.entries)
            ExpansionTile(
              title: Text(entry.key),
              children: [
                for (var i = 0; i < entry.value.length; i++)
                  ListTile(
                    leading: CircleAvatar(child: Text('${i + 1}')),
                    title: Text(entry.value[i]),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Pilot feedback: writes to the write-only `feedback` collection
/// (see firestore.rules — parents can create, nobody can read from a
/// client; Aakib reads it in the Firebase console during the pilot).
class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key, required this.familyId});

  final String familyId;

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final _messageController = TextEditingController();
  int _rating = 5;
  bool _busy = false;
  String? _status;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final message = _messageController.text.trim();
    if (message.isEmpty) {
      setState(() => _status = 'Pehle kuch likhein / Please write something.');
      return;
    }
    setState(() {
      _busy = true;
      _status = null;
    });
    try {
      final user = FirebaseAuth.instance.currentUser;
      await FirebaseFirestore.instance.collection('feedback').add({
        'uid': user?.uid,
        'familyId': widget.familyId,
        'rating': _rating,
        'message': message,
        'appVersion': appVersionLabel,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      setState(() {
        _status = 'Dhanyavaad! Feedback mil gaya. / Thanks, feedback sent.';
        _messageController.clear();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _status =
          'Feedback nahi gaya. Internet check karke dobara try karein. / '
          'Could not send. Check internet and retry.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pilot feedback / Apni raay dein')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'App kaisa laga? Kya kaam kiya, kya nahi? Aapki raay se '
              'hi ye app behtar hoga.\n'
              'How is the app working for your family?',
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text('Rating: '),
                for (var star = 1; star <= 5; star++)
                  IconButton(
                    icon: Icon(
                      star <= _rating ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                    ),
                    onPressed: () => setState(() => _rating = star),
                  ),
              ],
            ),
            TextField(
              controller: _messageController,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Feedback',
                border: OutlineInputBorder(),
              ),
            ),
            if (_status != null) ...[
              const SizedBox(height: 12),
              Text(_status!),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _busy ? null : _send,
              child: Text(_busy ? 'Bhej rahe hain…' : 'Feedback bhejein / Send'),
            ),
          ],
        ),
      ),
    );
  }
}
