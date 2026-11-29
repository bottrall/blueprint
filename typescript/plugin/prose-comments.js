const emptyOrAnnotation = /^[\s*]*(?:@|$)/u;
const lintDirective = /^\s*(?:oxlint|eslint)-(?:disable|enable)\b/u;
const coverageDirective = /^\s*(?:v8|c8|istanbul)\s+ignore\b/u;
const formatterDirective = /^\s*prettier-ignore\b/u;
const tripleSlashDirective = /^\/\s*<reference\b/u;

const nonProse = [
  emptyOrAnnotation,
  lintDirective,
  coverageDirective,
  formatterDirective,
  tripleSlashDirective,
];

export const refactorHint =
  "If the comment explains something the code can't show, refactor the code so it's obvious.";

export function isProse(comment) {
  return comment.type !== "Shebang" && !nonProse.some((pattern) => pattern.test(comment.value));
}
