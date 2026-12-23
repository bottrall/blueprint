import { describeRule } from "../support/rule-fixtures.js";

describeRule("no-comments", {
  messages: [
    "Delete the comment and make the code obvious: rename what's unclear, or redesign what needs explaining. Pin a why in a test only as a last resort. The one exception is a workaround for an actual issue in third-party code we don't control: say why it's needed and link the issue's URL. Never add a URL just to keep a comment.",
  ],
});
