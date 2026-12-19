const message =
  "Delete the comment and make the code obvious: rename what's unclear, or redesign what needs explaining. Pin a why in a test only as a last resort.";

const tripleSlashReference = /^\/\s*<reference\b/u;
const licenseNotice = /^[\s*]*(?:SPDX-License-Identifier:|Copyright\b)/u;
const releasePleaseMarker =
  /^\s*x-release-please-(?:(?:start-)?(?:version|major|minor|patch)|end)\s*$/u;

const machineInstructions = [tripleSlashReference, licenseNotice, releasePleaseMarker];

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
