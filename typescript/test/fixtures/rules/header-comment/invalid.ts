// Explains the whole function. ✗
function declared() {
  const first = 1;
  const second = 2;
  const third = 3;
  return first + second + third;
}

// The API rejects ✗
// an empty list. ✗
export function exported() {
  const first = 1;
  const second = 2;
  const third = 3;
  return first + second + third;
}

/** A JSDoc header. ✗ */
export const arrow = () => {
  const first = 1;
  const second = 2;
  const third = 3;
  return first + second + third;
};

type Total = () => number;

// A function-valued variable checked with satisfies. ✗
export const checked = (() => {
  const first = 1;
  const second = 2;
  const third = 3;
  return first + second + third;
}) satisfies Total;

// An expression body. ✗
const sum = (values: number[]) =>
  values
    .map((value) => value * 2)
    .filter((value) => value > 0)
    .reduce((total, value) => total + value, 0);

export class Box {
  // A method header. ✗
  open() {
    const first = 1;
    const second = 2;
    const third = 3;
    return first + second + third;
  }

  // A field holding a function. ✗
  close = () => {
    const first = 1;
    const second = 2;
    const third = 3;
    return first + second + third;
  };
}

export const handlers = {
  // An object method. ✗
  run() {
    const first = 1;
    const second = 2;
    const third = 3;
    return first + second + third;
  },
};

// A default export. ✗
export default () => {
  const first = 1;
  const second = 2;
  const third = 3;
  return first + second + third;
};

export { declared, sum };
