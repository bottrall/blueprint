function inside() {
  // A why about the whole function.
  return 1;
}

// A blank line separates this comment from the function.

function apart() {
  return 1;
}

const before = 1; // a trailing comment
function afterTrailing() {
  return 1;
}

// eslint-disable-next-line no-console -- the fixture logs
function directive() {
  console.log(1);
}

/** @returns the count */
function annotated() {
  return 1;
}

// A comment on a statement that passes a callback.
const doubled = [1, 2].map((value) => value * 2);

export { afterTrailing, annotated, apart, before, directive, doubled, inside };
