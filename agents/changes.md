## Making a change

These are mistakes no check can decide. Read them before you write and again before you hand back.

Before writing:

- Before adding a constant, regex, formula or helper, grep for one that already exists and call it, making it public if you must, rather than writing a second copy that can drift.
- Before writing a loop, format string or helper over a core type or a gem's objects, check that type's methods and use the built-in when one does the job.
- Before adding a new type, entry kind or file, check whether an existing one can carry the change. Write only what this change uses: a hook, ignore or config entry for something that doesn't exist yet belongs to the change that adds it.

While writing:

- When you branch on a value a library defines (an RBS type, a parser node, a Rack callable), list every variant, including wrappers, aliases and bare generics, and handle each one or send it to the documented "unsupported" result.
- A method that promises a domain error or result converts only the failures it expects into that result, by naming their classes. Anything unexpected propagates: never `rescue StandardError` or a bare `rescue` to keep a contract. Code in `rescue` and `ensure` must not raise. A loop that must survive a user's edit (a dev server, a watcher) rescues only the errors that edit can cause, reports them, and lets anything else crash.
- A size limit on input doesn't limit the work. For each parser of untrusted input, name what grows with it (error count, copied strings, digits, retries) and cap each one before doing the work.
- When one side writes a value and another reads it back, test the awkward values round-trip, and run any generator or diff twice to show the second run changes nothing.
- Don't add a fallback (`|| {}`, `&.`, a default) for a case no real input reaches; use `fetch` so a broken assumption fails loudly.

After a change:

- When behaviour changes, find every sentence in the README and guides about it and make each one match what the code checks.
- Docs describe the code as it is. What changed, since which version and how to upgrade go in the PR title and body, which become the changelog, never in a README, guide or comment. A breaking change gets a `!` in its title and a `BREAKING CHANGE:` footer saying what users must do.
- When a review finds a bug, fix its class: search the diff for the same shape and test each instance.
- A follow-up you mention in a PR body is an issue you file before merging.
