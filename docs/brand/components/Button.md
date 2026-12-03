# Button

Buttons start an action: 48px tall, `radius-control` corners, a sentence-case label that starts with a verb.

## Variants

- **Primary**: `brand-solid` fill with a white label in light; `brand` tint with an `on-brand` label in dark. One per view, for the main action.
- **Secondary**: `surface` fill, `hairline` border, `brand` label. Alternative routes such as the invitation.
- **Text**: `brand` label, no border, 44px. Small links such as "Forgot password?".
- **Sale and payment**: `sell` or `payment` fill, for the two money actions only. White label in light, dark label in dark. The label always says "sale" or "payment".
- **Floating action**: `brand-solid`, white, 16px corners. One per screen.

## States

Hover adds a soft shadow (primary) or a `brand` border (secondary). Focus shows a 3px `brand` outline 2px away. Disabled uses a `hairline` fill and `subtle` text.

## The consumer provides

The label, an optional 20px outlined icon before it, and the action.
