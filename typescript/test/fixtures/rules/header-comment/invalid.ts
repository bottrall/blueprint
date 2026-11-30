// Explains the whole function. ✗
function declared() {
  return 1;
}

// An empty function. ✗
function empty() {}

// The API rejects ✗
//
// an empty list.
export function exported() {
  return 1;
}

// The API rejects an empty list. ✗
// @returns the count
export function annotated() {
  return 1;
}

/** A JSDoc header. ✗ */
export const arrow = () => 1;

type Total = () => number;

// A function-valued variable checked with satisfies. ✗
export const checked = (() => 1) satisfies Total;

// An expression body. ✗
const sum = (values: number[]) => values.reduce((total, value) => total + value, 0);

export class Box {
  // A method header. ✗
  open() {
    return 1;
  }

  // A field holding a function. ✗
  close = () => 1;
}

export const handlers = {
  // An object method. ✗
  run() {
    return 1;
  },
};

// A default export. ✗
export default () => 1;

export { declared, empty, sum };
