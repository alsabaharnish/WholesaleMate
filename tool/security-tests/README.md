# Local Firestore rules regression tests

Requires Node.js 22+ and Java 21+. All tests use the local emulator and the
`demo-wholesalemate` project; no production project or credentials are needed.

From the repository root:

```sh
npm ci --prefix tool/security-tests
npx firebase-tools@15.25.1 emulators:exec --config firebase.test.json --only firestore --project demo-wholesalemate 'npm test --prefix tool/security-tests'
```

The emulator uses `127.0.0.1:8085`. The suite reloads `firestore.rules` and clears
only its demo database between tests. Expected permission denials may appear in
the emulator logs. Each test asserts whether the operation must succeed or fail.

The audit results and scope are recorded in `docs/security/security-audit.json`.
