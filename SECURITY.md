# Security policy

## Reporting a vulnerability

Email **connect@impact-sol.com** with the subject `SECURITY: WholesaleMate`.
Do not open a public GitHub issue for security problems.

Please include what you found, how to reproduce it, and what data or accounts
could be affected. Do not access, change or delete other people's data while
testing; use your own test account.

We aim to acknowledge reports within **3 working days** and to tell you what
we will do within **10 working days**. We will credit you if you want.

## Supported versions

Only the latest release on Google Play and the current web deployment receive
security fixes.

## Scope

In scope: the WholesaleMate Android app, the web app at
`wholesalemate-24327.web.app`, and the Firestore security rules in this repository.

Out of scope: Google/Firebase infrastructure itself, social engineering, denial
of service, and findings that require a rooted device or physical access to an
unlocked phone.

## For maintainers

How the system is protected, the open risks and the rules for handling secrets
are in [docs/security/security-model.md](docs/security/security-model.md).
Incidents follow [docs/operations/incident-response.md](docs/operations/incident-response.md).
