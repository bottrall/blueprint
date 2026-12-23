const message =
  "Delete the comment and make the code obvious: rename what's unclear, or redesign what needs explaining. Pin a why in a test only as a last resort. The one exception is a workaround for an actual issue in third-party code we don't control: say why it's needed and link the issue's URL. Never add a URL just to keep a comment.";

const tripleSlashReference = /^\/\s*<reference\b/u;
const licenseNotice = /^[\s*]*(?:SPDX-License-Identifier:|Copyright\b)/u;
const releasePleaseMarker =
  /^\s*x-release-please-(?:(?:start-)?(?:version|major|minor|patch)|end)\s*$/u;

const suppression =
  /^[\s*/]*(?:(?:oxlint|eslint)-(?:disable|enable)|@ts-(?:ignore|expect-error|nocheck)|(?:prettier|oxfmt)-ignore|(?:v8|c8|istanbul|node:coverage)\s+(?:ignore|disable|enable))\b/mu;
const url = /\bhttps?:\/\/[^\s/]/u;

const machineInstructions = [tripleSlashReference, licenseNotice, releasePleaseMarker];

function isMachineInstruction(comment) {
  return (
    comment.type === "Shebang" || machineInstructions.some((pattern) => pattern.test(comment.value))
  );
}

function isWholeLine(comment, sourceLines) {
  const { line, column } = comment.loc.start;
  return comment.type === "Line" && sourceLines[line - 1].slice(0, column).trim() === "";
}

function continuesComment(above, below, sourceLines) {
  return (
    below.loc.start.line === above.loc.end.line + 1 &&
    [above, below].every(
      (comment) => isWholeLine(comment, sourceLines) && !suppression.test(comment.value),
    )
  );
}

function groupWrappedLines(comments, sourceLines) {
  const starts = comments.flatMap((comment, index) =>
    index > 0 && continuesComment(comments[index - 1], comment, sourceLines) ? [] : [index],
  );
  return starts.map((start, index) => comments.slice(start, starts[index + 1]));
}

function linksIssue(lines) {
  return (
    lines.some(({ value }) => url.test(value)) &&
    !lines.some(({ value }) => suppression.test(value))
  );
}

export default {
  meta: {
    type: "suggestion",
    docs: {
      description:
        "Disallow comments other than machine instructions, license notices and third-party issues linked by URL.",
    },
  },
  create(context) {
    return {
      Program: () =>
        groupWrappedLines(
          context.sourceCode.getAllComments().filter((comment) => !isMachineInstruction(comment)),
          context.sourceCode.lines,
        )
          .filter((lines) => !linksIssue(lines))
          .flat()
          .forEach((comment) => context.report({ loc: comment.loc, message })),
    };
  },
};
