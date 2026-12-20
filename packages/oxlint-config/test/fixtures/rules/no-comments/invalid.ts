// The API rejects an empty list. ✗
const total = 1 + 1; // the slow path ✗
/* A block comment. ✗ */
/** ✗
 * A JSDoc comment.
 */
/** @type {number} ✗ */
const typed = 1;
// @ts-ignore the old API ✗
// prettier-ignore ✗
// A comment that mentions eslint-disable in prose. ✗

export { total, typed };

export const prose = "1.0.0"; // x-release-please-version, bumped on release ✗
