import { isProse, refactorHint } from "../prose-comments.js";

const message = `Don't comment a test: say it in the test's name or an assertion message. ${refactorHint}`;

export default {
  meta: {
    type: "suggestion",
    docs: { description: "Disallow prose comments in test files." },
  },
  create(context) {
    return {
      Program: () =>
        context.sourceCode
          .getAllComments()
          .filter((comment) => isProse(comment))
          .forEach((comment) => context.report({ loc: comment.loc, message })),
    };
  },
};
