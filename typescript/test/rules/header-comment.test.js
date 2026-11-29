import { describeRule } from "../support/rule-fixtures.js";

describeRule("header-comment", {
  messages: [
    "Put the why at the line it explains, not above the method. If the comment explains something the code can't show, refactor the code so it's obvious.",
  ],
});
