import { describeRule } from "../support/rule-fixtures.js";

describeRule("header-comment", {
  messages: [
    "Put the why at the line it explains. A why about the whole method goes on the first line inside it, not above it. If the comment explains something the code can't show, refactor the code so it's obvious.",
  ],
});
