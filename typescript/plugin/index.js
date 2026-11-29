import ambientState from "./rules/ambient-state.js";
import headerComment from "./rules/header-comment.js";
import noArgumentMutation from "./rules/no-argument-mutation.js";
import noExplicitReturnTypes from "./rules/no-explicit-return-types.js";
import noHistoryComments from "./rules/no-history-comments.js";
import noInheritance from "./rules/no-inheritance.js";
import noScreamingCase from "./rules/no-screaming-case.js";
import noTestComments from "./rules/no-test-comments.js";
import noTypeCasts from "./rules/no-type-casts.js";
import noUnlintableClasses from "./rules/no-unlintable-classes.js";
import requireColocatedTest from "./rules/require-colocated-test.js";
import requireDisableDescription from "./rules/require-disable-description.js";
import testOrder from "./rules/test-order.js";

// A rule's lint id is `<meta.name>/<key>` — e.g. `bottrall/no-explicit-return-types`.
export default {
  meta: { name: "bottrall" },
  rules: {
    "ambient-state": ambientState,
    "header-comment": headerComment,
    "no-argument-mutation": noArgumentMutation,
    "no-explicit-return-types": noExplicitReturnTypes,
    "no-history-comments": noHistoryComments,
    "no-inheritance": noInheritance,
    "no-screaming-case": noScreamingCase,
    "no-test-comments": noTestComments,
    "no-type-casts": noTypeCasts,
    "no-unlintable-classes": noUnlintableClasses,
    "require-colocated-test": requireColocatedTest,
    "require-disable-description": requireDisableDescription,
    "test-order": testOrder,
  },
};
