// Three lines are short enough for a header.
function short() {
  const first = 1;
  const second = 2;
  return first + second;
}

// An empty function.
function empty() {}

// A blank line separates this comment from the function.

function apart() {
  const first = 1;
  const second = 2;
  const third = 3;
  return first + second + third;
}

const before = 1; // a trailing comment
function afterTrailing() {
  const first = 1;
  const second = 2;
  const third = 3;
  return first + second + third;
}

// eslint-disable-next-line no-console -- the fixture logs
function directive() {
  const first = 1;
  const second = 2;
  console.log(first + second);
  return first + second;
}

// A comment on a statement that passes a callback.
const doubled = [1, 2].map((value) => {
  const first = value;
  const second = value;
  const third = value;
  return first + second + third;
});

export { afterTrailing, apart, before, directive, doubled, empty, short };
