import { describeRule } from "../support/rule-fixtures.js";

describeRule("no-history-comments", {
  messages: [
    "Say what the code does now: drop the history, TODO or tool version, and file an issue for work left to do. If the comment explains something the code can't show, refactor the code so it's obvious.",
  ],
});
