# Firebase setup

1. Create a Firebase project.
2. Enable Email/Password Auth.
3. Enable Cloud Firestore.
4. Run:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

5. Copy the generated native config files into the project.
6. Replace Firestore rules with `firestore.rules` during development.

The app catches Firebase initialization errors and can run in guest mode before Firebase is configured.
