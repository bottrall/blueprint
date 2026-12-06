import ambientState from "./rules/ambient-state.js";
import noArgumentMutation from "./rules/no-argument-mutation.js";
import noComments from "./rules/no-comments.js";
import noExplicitReturnTypes from "./rules/no-explicit-return-types.js";
import noInheritance from "./rules/no-inheritance.js";
import noScreamingCase from "./rules/no-screaming-case.js";
import noTypeCasts from "./rules/no-type-casts.js";
import noUnlintableClasses from "./rules/no-unlintable-classes.js";
import requireColocatedTest from "./rules/require-colocated-test.js";
import requireDisableDescription from "./rules/require-disable-description.js";
import testOrder from "./rules/test-order.js";

export default {
  meta: { name: "bottrall" },
  rules: {
    "ambient-state": ambientState,
    "no-argument-mutation": noArgumentMutation,
    "no-comments": noComments,
    "no-explicit-return-types": noExplicitReturnTypes,
    "no-inheritance": noInheritance,
    "no-screaming-case": noScreamingCase,
    "no-type-casts": noTypeCasts,
    "no-unlintable-classes": noUnlintableClasses,
    "require-colocated-test": requireColocatedTest,
    "require-disable-description": requireDisableDescription,
    "test-order": testOrder,
  },
};
