// A URL with no host: https:// ✗
export const noHost = 1;

// Prose apart from the linked comment. ✗

// https://github.com/example/api/issues/1
export const blankLineBetween = 2;

export const trailing = 3; // https://github.com/example/api/issues/1
// Prose below a trailing link. ✗
export const belowTrailing = 4;

/* https://github.com/example/api/issues/1 */
// Prose below a linked block. ✗
export const belowBlock = 5;

// https://github.com/example/api/issues/1
export const linked = 6; // the slow path ✗

// SPDX-License-Identifier: MIT https://spdx.org/licenses/MIT.html
// Prose below a license notice. ✗
export const belowLicense = 7;
