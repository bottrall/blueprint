import { describeRule } from "../support/rule-fixtures.js";

describeRule("no-comments", {
  messages: [
    "Delete the comment. Name things so the code says what it does; a why the code can't show is a test named for the behaviour and its reason.",
  ],
});
