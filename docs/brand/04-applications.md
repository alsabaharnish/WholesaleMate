# Applications

How the brand is applied today, and how to apply it to new material. The pictures are in the Store listing group.

## The app

- **Sign-in card.** A white card (`radius-lg`) on `canvas` overlapping a Ledger Violet ledger band (`BrandBackdrop`) on phones, beside a Ledger Violet panel on wide screens; centred, at most 420px wide (`auth-card`). The 56px logo tile with its violet glow sits beside the name, then an eyebrow, the "Sign in" heading, the fields, a full-width primary button, and the invitation route as a secondary button. The endorsement line closes the card.
- **Navigation.** Phones use a white bottom bar (72px) with a `brand-container` indicator. Tablets use a navigation rail. Desktops use the dark `nav-surface` column, with the 38px tile and the name in white at the top and the selected item filled with `nav-selected`.
- **Dashboard.** The headline due sits on the flat Ledger Violet hero panel (`hero`), in white `display` with tabular figures, with today's sales and payments beneath it. Below it, white cards on `canvas`: quick actions, the last seven days and the all-time totals. Sales use `sell`, payments `payment`, each with its word.
- **Ledger.** Each row reads: date, what happened (Sale or Payment), amount, running due. Amounts align right in tabular figures.
- **Store switcher.** "All stores" for the combined view, or one store by name. A suspended store shows a `warning` tag and stays readable.
- **Dark theme.** Follows the device. Every token has a dark value; check both themes for every new screen.

## Google Play listing

| Asset | File | Notes |
| --- | --- | --- |
| App icon | `play-store-icon.png` | 512 × 512, the square violet tile; Play applies its own corner mask |
| Feature graphic | `play-feature-graphic.png` | 1024 × 500. Left: `store-tint` ground, a short violet rule, eyebrow, the name in `store-ink`, the descriptor and the tagline. Right: a Ledger Violet panel with the white ledger |
| Phone screenshots | `screenshot-01-sign-in.jpg`, `screenshot-02-invitation.jpg` | 1080 × 1920, from the signed release build, with no credentials or customer data |
| Developer name | Impact Sol | Published from Impact Sol's organisation developer account |

New screenshots:

- Take them from the signed build in an isolated test account, with made-up stores and customers that are clearly sample data.
- Show one task per screenshot: the dashboard, a customer ledger, recording a payment, a WhatsApp reminder, the store switcher.
- If you add a caption band, use a `store-tint` or Ledger Violet band above the phone, one short sentence-case line in Inter 800, and nothing else.
- Give every screenshot alternative text that describes the screen.

## Web pages

The privacy policy (`privacy.html`) and account deletion page (`delete-account.html`) are served from Firebase Hosting.

- Page title: "WholesaleMate Privacy Policy", "Delete your WholesaleMate account".
- Use a `canvas` background, `ink` text and `brand` links, in light and dark themes, with lines no longer than about 70 characters.
- End each page with the endorsement line and connect@impact-sol.com.
- The web app's theme colour is Ledger Violet; its background colour is `canvas`.

## Documentation

The WholesaleMate documentation set (requirements, design, test plan, user manual and runbook) is written by Impact Sol about the product.

- The cover says "WholesaleMate" as the title and "A product of Impact Sol" beneath it, with the version and date.
- Use Inter for headings and text, Ledger Violet for headings' accent rules and links, and `ink` for text.
- Use real screenshots, never mock-ups that show features the app does not have.

## Social posts

- Square 1080 × 1080px or portrait 1080 × 1350px, as Impact Sol proposes for its own posts.
- A white, `store-tint` or Ledger Violet ground. The headline in Inter 800, sentence case. Supporting text in Inter 400.
- The lockup or tile in a corner, with its clear space, and "A product of Impact Sol" in small text.
- One message per post. Show the app, not stock photos.
- Profile picture: `wholesalemate-tile.png`. Check that a round crop leaves the whole ledger visible.

## Slides

- White content slides and Ledger Violet title and section slides, with the white lockup.
- Headings in Inter 800, text in Inter 400, at least 18pt.
- The lockup on the first and last slides; the tile small in a corner elsewhere. Put "A product of Impact Sol" on the first and last slides.
- When WholesaleMate appears inside an Impact Sol deck, Impact Sol's slide rules apply and WholesaleMate appears as a product: its tile and name on a plain panel.

## Email

- Support replies come from Impact Sol, use Impact Sol's email signature, and put "WholesaleMate" in the subject.
- Email stays in Arial or Helvetica, as Impact Sol's signature does.
