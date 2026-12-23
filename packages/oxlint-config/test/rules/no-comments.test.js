import { describeRule } from "../support/rule-fixtures.js";

describeRule("no-comments", {
  messages: [
    "Delete the comment: rename or redesign until the code is obvious. The only exception is a workaround for a third-party issue, with its URL. Never add a URL just to keep a comment.",
  ],
});
