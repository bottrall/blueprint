import { describeRule } from "../support/rule-fixtures.js";

describeRule("no-test-comments", {
  messages: [
    "Don't comment a test: say it in the test's name or an assertion message. If the comment explains something the code can't show, refactor the code so it's obvious.",
  ],
});
