# THINE LOCK Admin V1 (Flutter UI Prototype)

## Included
- Bengali + English admin dashboard
- Sales / outstanding / overdue / customer summary cards
- Add customer / phone sale form
- Customer record detail view
- Demo records for preview

## Run
1. Install Flutter SDK and Android Studio.
2. In this folder run:
   flutter pub get
   flutter run

## Important limitations
This is a UI prototype only. Records are stored in app memory and disappear when the app restarts.
It does not yet include Firebase, authentication, cloud backup, payment gateway verification,
Android Enterprise enrollment, Device Owner provisioning, or remote device restrictions.
Do not use it to lock or manage customer devices yet.

## Next development steps
1. Add secure owner-only authentication.
2. Add Firestore data model and security rules.
3. Add immutable payment ledger and audit log.
4. Add a tested Android Enterprise / EMM enrollment workflow for supported devices.
5. Add transparent customer consent, grace-period handling, dispute/safety exceptions,
   and verified payment-to-unlock workflow.