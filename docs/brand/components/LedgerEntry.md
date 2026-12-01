# LedgerEntry

One row of a ledger: what happened, when, how much, and the due after it.

- The title starts with the word **Sale** or **Payment**, so the meaning never rests on colour.
- A sale shows a plus sign in `sell`; a payment a minus sign in `payment`. The amount is bold, right-aligned, in tabular figures.
- Under the amount, the running due in `subtle`.
- The meta line gives the time ("Today", "Yesterday" or a date) and the store.
- Rows are at least 48px tall and separated by `hairline` rules inside one card.
- The names and amounts in the preview are sample data.

## The consumer provides

Entry type, customer, time, store, amount and the due after the entry.
