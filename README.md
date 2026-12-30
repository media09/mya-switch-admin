# MYA SWITCH Admin

Flutter/Firebase administration console for the production MYA SWITCH user application.

## Repository boundary

- This repository is the only repository to modify for Admin development.
- `media09/mya-switch` is a read-only reference for user-side Firestore schemas and existing financial callable contracts.
- Never deploy the Admin repository's Functions as the default codebase. Admin callables are isolated in the `admin` Functions codebase so the production user's Functions are not replaced or deleted.

## Transaction classification

### Automatically processed — monitoring only
- MTN Mobile Money wallet top-ups: `fund_transactions`
- PayPal wallet top-ups: `paypal_wallet_topups`
- Successful PayPal captures create their wallet history in `fund_transactions`.
- Admin can inspect status and details but must not approve, reject, or manually credit these payments.

### Administrator review
- KYC submissions: `kyc_submissions`
- Wallet-funded local transfers, airtime purchases, prepaid card and bank transfer requests: `mtn_payments`
- Western Union send/receive: `west_union`
- Verto international transfers: `transactions` where `transfer_type == verto`
- Wallet withdrawals: `withdrawals`
- User bank accounts: `users/{uid}/bank_accounts`

All financial state changes must use server-side callable functions. Never edit wallet balances or financial statuses directly from the Flutter UI.

## Firebase setup

The Firebase project is `myapay-32b04`. Admin login and callable functions require the Firebase Auth custom claim `admin: true`. An entry in an `admins` Firestore collection alone is not sufficient.

Grant or revoke the claim using a trusted operator workstation with Firebase Admin SDK Application Default Credentials:

```bash
gcloud auth application-default login
npm --prefix admin-functions install
node admin-functions/scripts/manage-admin.js grant FIREBASE_AUTH_UID
```

Replace `FIREBASE_AUTH_UID` with the Firebase Authentication UID of the authorized administrator. Never commit service-account keys or credentials. After changing the claim, the administrator must sign out and sign in again.

Install and deploy only the isolated Admin callable codebase:

```bash
npm --prefix admin-functions install
firebase deploy --only functions:admin --project myapay-32b04
```

This must not be replaced with `firebase deploy --only functions`, because the latter may target other codebases.

## Flutter validation and build

```bash
flutter pub get
flutter analyze
flutter test
flutter build web --release
```

The Firebase Hosting target is deliberately isolated as `admin` so it cannot overwrite the production user's default Hosting site. First inspect existing sites, then create and bind a dedicated Admin site if it does not already exist:

```bash
firebase hosting:sites:list --project myapay-32b04
firebase hosting:sites:create mya-switch-admin --project myapay-32b04
firebase target:apply hosting admin mya-switch-admin --project myapay-32b04
flutter build web --release
firebase deploy --only hosting:admin --project myapay-32b04
```

If the `mya-switch-admin` site already exists, skip the create command. Never deploy with `--only hosting` without the `admin` target.

## Security notes

- Server-side callables verify the Firebase Auth `admin` custom claim.
- KYC and bank-account reviews are transactional and record reviewer UID/email, decision, reason and timestamps in the record and `admin_audit_logs`.
- Financial review callables in the production backend record their processing UID, status, notes, timestamps and refund/payment references on the transaction record; Admin exposes those fields in the full detail view.
- Wallet-funded rejections use the existing refund-aware `adminProcessWalletFundRequest` callable from the production backend.
- Withdrawal and Verto actions use existing idempotent server-side callables from the production backend.
- Western Union receive approval requires an independently verified provider reference.
- Sensitive credentials, PINs, tokens, password hashes and private keys must never be displayed in Admin.
- Read access to the relevant Firestore documents, Storage objects and collection-group queries must be granted to authorized admins by the deployed Firebase Security Rules. The app cannot override restrictive Rules.
