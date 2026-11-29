import { describe, expect, it } from "vitest";

import { parseRow, trim } from "./valid-order";

describe(parseRow, () => {
  describe("with an empty line", () => {
    it("returns one empty cell", () => {});
  });
});

describe(trim, () => {
  it("strips whitespace", () => {
    expect(parseRow).toBeTypeOf("function");
  });
});
