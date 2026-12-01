# Logo

Pictures of correct and incorrect use are in the `Logo` component; the files are in the Logos group.

## The idea

The mark is a **ledger**: a bound book with its spine on the left and three lines of entries, the last one shorter, like a page still being written. It stands for the book every wholesaler keeps, the *khata*. It is drawn on a 108-unit grid as one white shape, so it stays crisp from a 16px favicon to a billboard.

The ledger sits on a **Ledger Violet tile**. On Android the tile is the adaptive icon's background, `@color/launcher_background` #6559e8, and the ledger is `ic_launcher_foreground`. The same drawing is used for the Play Store icon and the feature graphic.

The name is set in **Inter ExtraBold (800)** with tracking of −0.02em and converted to outlines, so it looks the same everywhere and is never retyped.

## Which file to use

| Need | File |
| --- | --- |
| **Main logo** on white or light grounds (the default) | `wholesalemate-lockup.svg` (or `.png`, 1150 × 240) |
| Main logo on dark grounds, including `nav-surface` | `wholesalemate-lockup-white.svg` (or `.png`) |
| One colour, where violet cannot print | `wholesalemate-lockup-mono.svg` (ink tile, white ledger) |
| The tile alone: in-app headers, avatars, social profile pictures | `wholesalemate-tile.svg` (or `.png`, 1024 × 1024) |
| App icon for Google Play and launchers (square; the store adds its own mask) | `wholesalemate-app-icon.svg`, `play-store-icon.png` |
| The ledger without a tile, small on screen | `wholesalemate-glyph.svg` (violet), `-white`, `-mono` (ink) |
| The name alone, where the tile is already on screen | `wholesalemate-wordmark.svg`, `-white` |

## Colour versions

- **Full colour on light:** violet tile, white ledger, `ink` name. The default.
- **Full colour on dark:** the stronger `brand-solid` violet (#6c5ff0) tile, white ledger, white name.
- **One colour:** an `ink` tile with a white ledger and an `ink` name, only where violet cannot be reproduced.
- Place the logo on white, `canvas`, `store-tint`, `nav-surface` or another plain ground. The tile needs 3:1 against its ground: Ledger Violet (`brand-solid`) on `nav-surface` is 3.4:1, on white 5.1:1.
- The ledger is always white on a tile. Never put a violet ledger on a violet ground.

## Lockup proportions

- The tile's corner radius is **29%** of its side (`radius-tile`), as in the app (11px on a 38px tile).
- In the lockup, the tile is **2.9 times the name's cap height**, and the gap between tile and name is **26% of the tile**.
- The name's capitals are centred on the tile.

## Clear space

Keep empty space of at least **a quarter of the tile's height** on every side of the lockup or tile. On the 120-unit lockup that is 30 units. The SVG and PNG files are cropped tight, so add this space yourself.

## Size

- Lockup: at least **120px wide** on screen and 30mm in print.
- Tile: at least **24px**. Below 24px use the glyph alone, at least 16px tall.
- In the app's navigation the tile is 38px with the name at 17px; on the sign-in card it is 56px.

## With Impact Sol

Use the endorsement in *Part of the Impact Sol family* and the `Endorsement` component. WholesaleMate comes first and larger; "A product of Impact Sol" follows. Never merge the ledger and Impact Sol's symbol, and never place the gold Sun inside WholesaleMate artwork.

## Do not

- Retype the name in another font or weight, or change its tracking.
- Stretch, squash, rotate, outline or add effects. The glow under the large tile on the sign-in screen (`shadow-logo`) is the only effect allowed.
- Fill the tile with a gradient. The app's sign-in logo still uses a slight gradient; see *Bringing the product in line*.
- Use the Material storefront icon, a shopping cart or any other glyph as the logo.
- Recolour the tile in sale red, payment green or Impact Sol's Forest.
- Put the logo on a busy photo or a screenshot without a plain panel behind it.
- Add a full stop, a tagline or "App" to the lockup.
