# Notice

An inline message about the state of an account, a store or a task.

- **Warning** (`warning-container`, `warning` icon): pending approval, a store request.
- **Error** (`error-container`, `error` icon): suspended, failed to load. Says what still works and what to do.
- **Info** (`brand-container`): guidance.
- A bold title when the message needs one, then one or two plain sentences. No exclamation marks.
- Use `role="status"` for information and `role="alert"` only for errors that block the task.

## The consumer provides

The variant, an optional title and the message, from the app's localised strings.
