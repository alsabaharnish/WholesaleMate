# Glossary

| Term | Meaning |
| --- | --- |
| **Wholesaler** | A paying business using WholesaleMate. Owns one account (`businesses/{uid}`) and one or more stores. |
| **Business** | The wholesaler's umbrella account, e.g. "Khan Trade". |
| **Store** | One wholesale shop with its own books, e.g. "Khan Glass". Created only by a controller. |
| **Store request** | A wholesaler's application for a new store, approved or rejected by a controller. |
| **Customer** / **retailer** | A shop that buys from the wholesaler. Identity only (name, phone, NID); holds no money. |
| **Store-customer account** | A customer's account at one store (`storeCustomers/{storeId}_{customerId}`): opening balance, notes, active flag. |
| **Transaction** / **entry** | One ledger line: a **sale** (`sell`, increases due) or a **payment** (decreases due). |
| **Opening balance** | Due carried in from before the customer was added to WholesaleMate. |
| **Due** | What a customer owes a store: opening balance + sales − payments. Negative = advance. |
| **Credit limit** | The most a customer may owe one store (`creditLimit` on the store-customer account). A sale above it shows a warning; it is never blocked. |
| **Promised date** | The day a customer said they will pay one store (`promiseDate`). Drives the "promised payments to collect" card and the dues filter. |
| **Account terms** | The credit limit and promised date together. |
| **Due ageing** | Grouping dues by how long they have been outstanding. |
| **All stores** | The combined view across every *active* store of a wholesaler. |
| **Controller** / **system controller** | Impact Sol operator who runs the service. Cross-tenant read; administers accounts and stores; cannot write ledgers. |
| **Control Center** | The controller's dashboard in the app. |
| **Invitation** | `wholesalerInvites/{email}` created by a controller. Optional since open sign-up: it pre-fills the business, and a waiting one must be claimed by its email. |
| **Pending / active / suspended** | Account or store status. Only `active` allows use; `suspended` stores stay readable. |
| **Inactive customer** | A customer or account switched off; history kept, no new entries. |
| **Tenant** | One wholesaler's data, isolated by `ownerId`. |
| **`ownerId`** | The wholesaler's Firebase Auth UID, stamped on every tenant document. |
| **Spark plan** | Firebase's free tier. WholesaleMate is designed to run on it. |
| **WriteOutcome** | `synced` (server has it) or `pending` (saved on the device, will sync). |
| **Poisha** | 1/100 taka. Amounts allow at most two decimals. |
| **NID** | Bangladesh National ID number. Optional, sensitive. |
| **bKash** | Bangladesh mobile payment service; customers may have a bKash number. |
| **ARB fragment** | A per-area translation file in `lib/l10n/src/`. |
| **Upload key** | The private key that signs bundles uploaded to Google Play. |
| **ADR** | Architecture decision record (`docs/adr/`). |
