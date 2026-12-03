# FormField

A labelled text field: `surface` fill, a 1px `outline` border (3:1), `radius-control` corners, a leading outlined icon, and help or error text below.

- The label is always visible above the field, in `subtle`. A placeholder is an example, never the label.
- Focus: a 1.6px `brand` border.
- Error: an `error` border and a sentence in `error` that says how to fix it ("Use at least 8 characters."), linked with `aria-describedby`.
- Amounts use tabular figures and the ৳ sign.
- Inputs are at least 52px tall; input text is 16px so phones do not zoom.

## The consumer provides

The label, an icon, the input type, help text and validation messages.
