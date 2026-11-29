import { describeRule } from "../support/rule-fixtures.js";

describeRule("ambient-state", {
  messages: [
    "Process-wide state is a collaborator: read it at the entry point and pass it in as a parameter (its default value may read it).",
  ],
});
