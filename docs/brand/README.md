# WholesaleMate brand book

> Snapshot saved 1 December 2026. The live brand book, with colour swatches, type specimens and component previews, is the WholesaleMate design system: https://claude.ai/artifact/SPLsYEVmPjEAPPdHnMwquv. Parent standards: the Impact Sol design system, https://claude.ai/artifact/KCjsGHpzLw19KQgHDFZvmC. If the two differ, the live version is current.

Sections: [Brand foundations](00-brand-foundations.md) · [Part of the Impact Sol family](01-impact-sol-family.md) · [Logo](02-logo.md) · [Writing](03-writing.md) · [Applications](04-applications.md) · [Bringing the product in line, and decisions](05-alignment-and-decisions.md). Tokens: [tokens.json](tokens.json). Logo files: [logos/](logos/). Component guidelines: [components/](components/README.md). Impact Sol's logo for the endorsement: [impact-sol/](impact-sol/README.md). Related: the logo options board, https://claude.ai/artifact/NLmcwaB7L7dvAiFiT3qmeW, and its animation, https://claude.ai/artifact/TzdZpNWCfuirKGs8iGok8D (explored on 1 December 2026; the current logo was kept).

WholesaleMate is a wholesale ledger app for Android and the web. Wholesalers use it to keep customers, sales, payments and outstanding dues for each of their stores. It is **a product of Impact Sol**, and this brand book makes it look, sound and behave like one.

Use this book for anything made in WholesaleMate's name: the app, the Google Play listing, store graphics, the privacy and account-deletion pages, documentation, social posts and slides. It sits under the **Impact Sol design system**, which sets the company-wide standards. Where this book says nothing, follow Impact Sol's book.

Start with *Brand foundations* for who the product is for, then *Part of the Impact Sol family* for what WholesaleMate shares with its parent and what it keeps as its own. Items marked **Proposed — needs approval** are not rules yet. Changes the app still needs to meet this standard are listed in *Bringing the product in line*.

## The essentials

- Write the name **WholesaleMate**: one word, capital W, capital M, no space.
- Always credit the company with the line **A product of Impact Sol**. Write Impact Sol exactly as its book says: capital I, capital S, one space, no full stop.
- The logo is the white **ledger** on Ledger Violet (`brand`). Use the files supplied. Never redraw it, and never use the storefront icon or any other glyph as the logo.
- Lead with Ledger Violet (`brand-solid`, #6559e8) on white (`surface`) and the cool grey page (`canvas`). Violet text and icons use the slightly deeper `brand`. Red (`sell`) means a sale, green (`payment`) means a payment, amber (`warning`) means pending. Each always comes with a word.
- Set everything in **Inter**, the same sans-serif Impact Sol uses, with tabular figures for money.
- Write like Impact Sol: practical, cautious and evidence-led. British English, sentence case, no invented users, numbers or results.
- Impact Sol's own colours (Forest and the gold Sun) appear only inside Impact Sol's logo and in the name in the endorsement line. They are never WholesaleMate UI colours.

## Name and tagline

- The product name is **WholesaleMate**, in every language, title, store listing, file name and alt text. In Bangla text it stays in Latin letters: "WholesaleMate হলো Impact Sol-এর একটি পণ্য।"
- Do not write "Wholesale Mate", "Wholesalemate", "wholesalemate", "WSM" or "W-Mate". The lowercase form belongs only in technical identifiers: the package `com.impact_sol.wholesalemate` and the Firebase project.
- The tagline is **Your wholesale ledger, store by store.** Use it word for word, in sentence case, ending with a full stop.
- The store descriptor is **Customers · Sales · Payments · Dues**, with middle dots, in that order.
- The endorsement line is **A product of Impact Sol**. In the Bangla app the credit line reads **তৈরি করেছে Impact Sol**; in Bangla sentences write **Impact Sol-এর একটি পণ্য**.

## Content fundamentals

WholesaleMate takes Impact Sol's tone: **practical, cautious and evidence-led**. A shop owner, a store assistant and a controller should all follow every line.

- Use plain words a wholesaler already uses: customer, sale, payment, due, store, ledger. Say "due", not "receivable"; "payment", not "remittance".
- Use "you" for the person using the app. Use "we" only for Impact Sol, in support and policy text.
- Use sentence case for screen titles, buttons and labels: "Record payment", "New ledger entry", "Complete wholesaler invitation". Capitals are only for small data labels (`caps-label`).
- Use British English, as the app already does: organised, authorised, colour.
- Buttons start with a verb and name the result: "Sign in", "Record sale", "Request a store".
- Errors say what happened and how to fix it: "Check the internet connection. The ledger reloads automatically once the connection returns."
- Make no claim without a record. Do not state user counts, ratings, savings or partner names unless they are confirmed and recorded.
- Money uses the taka sign with no space: ৳20,000 in English, with lakh grouping in Bangla (৳২০,০০০).

## Visual foundations

**Colour.** Ledger Violet `brand-solid` (#6559e8) is the brand: the logo, the app icon and every violet fill. Violet text, icons and links use `brand` (#5648d8), one step deeper, so they stay readable on every ground. White `surface` and cool grey `canvas` (#f5f6fa) are the grounds, `ink` (#1c1b1f) is the text, and `subtle` (#5c6178) the secondary text. Three signal colours carry the meaning of money: `sell` for sales, `payment` for payments, `warning` for anything pending. The dark navigation column uses `nav-surface`.

- Every text colour has at least 4.5:1 on every ground it is allowed on, in both themes: white, the canvas, its own container and its own soft tints. White on Ledger Violet is 5.1:1.
- **Fills use `brand-solid`; text and icons use `brand`.** In the dark theme `brand` is a light tint (#9e93ff) and button labels on it turn dark (`on-brand`). The logo tile keeps a strong violet in both themes.
- `sell`, `payment` and `warning` may be used as text on white, on the canvas and on their own containers at any size.
- Colour never carries a meaning alone. A sale says "Sale" or shows a plus sign; a payment says "Payment" or a minus sign; a pending state says "Pending".
- Gradients are not part of the brand. Use flat fills.

**Type.** Inter, in every material, for headings and text alike. A ledger is about figures, so headings and amounts use **tabular figures** so columns of money line up. Headings run heavy (800) with tight tracking, body text at 400 with 1.5 line height. Bangla falls back to Noto Sans Bengali. Inter has no taka sign, so ৳ also comes from Noto Sans Bengali; check that it sits at the same size as the figures beside it. Impact Sol's serif, Source Serif 4, stays with Impact Sol and is not used for WholesaleMate.

**Space and layout.** A 4px base: take gaps from `space-1` to `space-10`. Phones get 24px margins. Below 720px wide (`bp-compact`) the app uses a bottom navigation bar, up to 1180px a navigation rail, and above that the dark navigation column. Content stops at 1360px.

**Shape.** Soft, consistent corners: `radius-control` (14px) for buttons and inputs, `radius-card` (18px) for cards, `radius-lg` (24px) for dialogs, sheets and the sign-in card, `radius-sm` (10px) for icon and text buttons. These sit in the same band as Impact Sol's 10 to 24px corners.

**Borders and elevation.** Cards are white on the grey canvas with a decorative `hairline` border and the faint `shadow-card`. Menus and dialogs lift with `shadow-menu` and `shadow-dialog`. Only the large logo tile on the sign-in and splash screens carries the violet `shadow-logo`.

**Buttons.**

- Primary: `brand-solid` fill with a white label in light (`brand` tint with an `on-brand` label in dark), 48px tall, `radius-control`.
- Secondary: no fill, a 1px `hairline` border and a `brand` label. The label, not the border, marks it as a button.
- Text: a `brand` label, no border, 44px tall.
- Floating action: `brand-solid` fill, white icon, 16px corners. One per screen, for the main entry.
- Labels use the `label` style, in sentence case, verb first.

**Focus.** Inputs rest with a 1px `outline` border, which keeps their edge at 3:1, and show a 1.6px `brand` border when focused. Every control shows a visible focus indicator for keyboard and switch users. Never remove it.

**Motion.** Two durations and one curve: `motion-fast` (120ms) for state changes and `motion` (220ms) for transitions, easing out. Android uses the predictive-back page transition. When the device asks for reduced motion, motion stops.

**Imagery.** Use real screenshots of the app, taken in an isolated test account. Never show real customer names, phone numbers, NID numbers or balances. Do not use stock photos of warehouses, handshakes or glowing charts.

**Accessibility.** Design toward WCAG 2.2 Level AA, as Impact Sol does. It is a goal, not a certification.

- Text has at least 4.5:1 contrast with its background; large text, control borders and meaningful icons at least 3:1, in both themes.
- Touch targets are at least 48px (`target-min`), icon and text buttons 44px.
- Every field has a visible label, and every error says in words how to fix it.
- Screen readers hear a full sentence for each figure and link, as the endorsement line already does: "Email Impact Sol at connect@impact-sol.com".
- The app works with large system text: names shrink to fit rather than being cut off.

## Iconography

- Use Material Symbols in the **outlined** style, 24px, in the colour of the text beside them. This is what the app already uses.
- Put an icon beside words, never in place of them, except for universally known actions (close, back, search) that also have a tooltip and a screen-reader label.
- The **ledger** glyph is the logo. Do not use it as an ordinary icon, and do not use the storefront icon as the logo. Storefront may still mean "store" inside the app.
- Do not use emoji as icons.

## Components

Each component has a live preview and guidelines. They mirror the Flutter widgets in `lib/theme.dart`, `lib/widgets.dart` and `lib/login_screen.dart`.

- Brand: `Logo`, `Endorsement`.
- Actions: `Button`.
- Forms: `FormField`.
- Surfaces: `Card`, `StatTile`.
- Ledger: `LedgerEntry`, `StatusTag`.
- Feedback: `Notice`.

Their classes come from `components/bundle.css`, which reads the tokens.

## Logo at a glance

- The logo is a white ledger, a book with a spine and three lines, on a Ledger Violet tile.
- The **lockup** sets the tile beside the name in Inter ExtraBold. Use it wherever there is room.
- The **app icon** is the square violet version Android and Google Play mask into their own shapes.
- Keep clear space of a quarter of the tile's height on every side.
- When Impact Sol must appear with WholesaleMate, use the endorsement: WholesaleMate first, "A product of Impact Sol" second and smaller. Never merge the two logos.
- The files, sizes and things to avoid are in *Logo*.
