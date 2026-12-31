import 'package:flutter_test/flutter_test.dart';

import 'package:family_safety_parent/main.dart';

void main() {
  testWidgets('Shows setup-needed screen when Firebase is not configured',
      (WidgetTester tester) async {
    await tester.pumpWidget(const FamilySafetyParentApp(firebaseReady: false));

    expect(
      find.text('Firebase setup needed / Firebase setup baki hai'),
      findsOneWidget,
    );
  });
}
