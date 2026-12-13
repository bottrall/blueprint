import { describeRule } from "../support/rule-fixtures.js";

describeRule("no-argument-mutation", {
  messages: [
    "Don't mutate an argument: return a new value instead, for example `[...x]` or `{ ...x }`.",
  ],
});
