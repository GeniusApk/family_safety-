# Firebase Backend

1. Create a Firebase project.
2. Enable Authentication (Phone + Email), Firestore, Cloud Functions, FCM.
3. Deploy rules: `firebase deploy --only firestore:rules`
4. Deploy functions: `cd functions && npm install && firebase deploy --only functions`
5. Add parent and child Android apps; download `google-services.json`
   into each app module. Do not commit service-account keys.
