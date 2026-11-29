import { describe, it } from "vitest";

import { countRows, formatRow, parseRow } from "./invalid-order";

describe(countRows, () => {
  it("counts the rows", () => {});
});

describe(parseRow, () => { // ✗
  it("splits a line into cells", () => {});
});

describe(formatRow, () => { // ✗
  it("joins cells into a line", () => {});
});
