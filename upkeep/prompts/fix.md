CI failed on a branch that only updates dependencies. The failing CI log and the dependency diff are attached below. Make CI pass with the smallest correct change.

- Adapt the code, configuration or type signatures to the new versions. Don't revert, downgrade or pin back any dependency; if that is the only honest fix, change nothing and explain why.
- When one update causes a flood of errors, first check whether it's a known bug in that dependency: search its GitHub issues for the error. You have no GitHub token, so use the public API rather than `gh`: `curl -fsS 'https://api.github.com/search/issues?q=repo:OWNER/NAME+is:issue+KEYWORDS' | jq '.items[] | {title, state, html_url}'` (10 searches a minute). If it is a known bug, stop there: change nothing, and link the issue in your summary.
- Never switch off, loosen or suppress a lint rule or type check to make CI pass: no `Enabled: false`, no `Exclude:` or `Include:` narrowing, no disable or ignore comments, no lowered thresholds. When a linter reports new offences, fix the code the rule flags. If that fix is too large to make here, change nothing and say so; the PR stays red for a person to pick up.
- Follow the conventions in AGENTS.md, and use the project's own `bin/` scripts.
- Reproduce each failure locally before fixing it, then rerun the same command to confirm it passes. Run only the checks that failed, not the whole suite.
- If the repo has a `bin/generate`, it has already been run: don't revert its output.
- Don't commit, push, or touch anything under `.github/`. Leave your changes in the working tree.

Finish with a short summary for the pull request: the root cause, what you changed and why, and anything you are unsure about.
