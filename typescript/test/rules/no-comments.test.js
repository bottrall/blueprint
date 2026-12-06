import { describeRule } from "../support/rule-fixtures.js";

describeRule("no-comments", {
  messages: [
    "Delete the comment and make the code obvious: rename what's unclear, or redesign what needs explaining. Pin a why in a test only as a last resort.",
  ],
});
