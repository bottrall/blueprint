import { isProse, refactorHint } from "../prose-comments.js";

const message =
  "Say what the code does now: drop the history, TODO or tool version, " +
  `and file an issue for work left to do. ${refactorHint}`;

// "X is used to build Y" is the passive voice, not history.
const history =
  /\b(?:previously|no longer|for now|yet|todo|fixme|(?<!\b(?:is|are|be|been|being|was|were) )used to)\b/iu;
const toolVersion = /\b[A-Z][\w-]*\s+v?\d+\.\d+|\b[a-z][\w-]*\s+v?\d+\.\d+\.\d+/u;
const codeSpan = /`[^`]*`/gu;

function isStale(comment) {
  const prose = comment.value.replaceAll(codeSpan, "");
  return history.test(prose) || toolVersion.test(prose);
}

export default {
  meta: {
    type: "suggestion",
    docs: { description: "Disallow history, deferred work and tool versions in comments." },
  },
  create(context) {
    return {
      Program: () =>
        context.sourceCode
          .getAllComments()
          .filter((comment) => isProse(comment) && isStale(comment))
          .forEach((comment) => context.report({ loc: comment.loc, message })),
    };
  },
};
