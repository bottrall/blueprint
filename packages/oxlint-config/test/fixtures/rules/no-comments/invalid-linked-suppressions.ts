// eslint-disable-next-line no-console -- https://github.com/example/api/issues/1 ✗
console.log(1);
/* oxlint-disable no-debugger -- https://github.com/example/api/issues/1 ✗ */
debugger;
/* oxlint-enable no-debugger -- https://github.com/example/api/issues/1 ✗ */

// https://github.com/example/api/issues/1
// @ts-expect-error the types are wrong ✗
export const label: string = 1;
/* https://github.com/example/api/issues/1 ✗
 * @ts-ignore */
export const count: number = "1";
/// @ts-ignore https://github.com/example/api/issues/1 ✗
export const size: number = "1";

// prettier-ignore https://github.com/example/api/issues/1 ✗
export const spaced = 1;
// oxfmt-ignore https://github.com/example/api/issues/1 ✗
export const spacedByOxfmt = 1;

/* v8 ignore next -- https://github.com/example/api/issues/1 ✗ */
export const guarded = () => 1;
/* c8 ignore next -- https://github.com/example/api/issues/1 ✗ */
export const guardedByC8 = () => 2;
/* istanbul ignore next -- https://github.com/example/api/issues/1 ✗ */
export const guardedByIstanbul = () => 3;
/* node:coverage disable -- https://github.com/example/api/issues/1 ✗ */
export const guardedByNode = () => 4;
