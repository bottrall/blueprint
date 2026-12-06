const message =
  "Delete the comment and make the code obvious: rename what's unclear, or redesign what needs explaining. Pin a why in a test only as a last resort.";

const lintDirective = /^\s*(?:oxlint|eslint)-(?:disable|enable)\b/u;
const typeScriptDirective = /^\s*@ts-expect-error\b/u;
const tripleSlashReference = /^\/\s*<reference\b/u;
const licenseNotice = /^[\s*]*(?:SPDX-License-Identifier:|Copyright\b)/u;

const coverageDirective = /^\s*(?:v8|c8|istanbul)\s+ignore\b/u;

const machineInstructions = [
  lintDirective,
  typeScriptDirective,
  tripleSlashReference,
  coverageDirective,
  licenseNotice,
];

function isMachineInstruction(comment) {
  return (
    comment.type === "Shebang" || machineInstructions.some((pattern) => pattern.test(comment.value))
  );
}

export default {
  meta: {
    type: "suggestion",
    docs: { description: "Disallow comments other than machine instructions and license notices." },
  },
  create(context) {
    return {
      Program: () =>
        context.sourceCode
          .getAllComments()
          .filter((comment) => !isMachineInstruction(comment))
          .forEach((comment) => context.report({ loc: comment.loc, message })),
    };
  },
};
