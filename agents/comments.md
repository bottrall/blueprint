## Comments and documentation

**The default is no comment.** Names, types, and structure carry the meaning; when they don't, fix them rather than explain them. Delete the comment and read the code cold: if the intent is still recoverable, it stays deleted. Keep only a _why_ the code can't show — a non-local constraint, an external quirk, a deliberate tradeoff, a safety invariant — and put it at the line it explains, not in a header.

Never: a restatement of the code (appending "so that…" doesn't rescue it), types the type system already states, history ("was X, now Y"), a TODO or a tool version (`Bottrall/NoHistoryComments` and `bottrall/no-history-comments` flag the words they can see). A test carries no comments: its name or an assertion message says it (`Bottrall/NoTestComments`, `bottrall/no-test-comments`).

Only a why about the whole method sits above it, and only on a method whose body is three lines or fewer (`Bottrall/HeaderComment`, `bottrall/header-comment`); rbs-inline copies that comment into the generated signature. A comment your change made false is yours to fix, even when its lines aren't in the diff. Don't list cases in a comment; name the rule that selects them.

Documentation lives in the guides, not in comments. What a signature can't express — what a method raises, ordering guarantees, what an implementer must honour — is documented there.
