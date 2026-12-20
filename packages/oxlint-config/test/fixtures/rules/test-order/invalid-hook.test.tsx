import { describe, it } from "vitest";

import { useRows, useTotal } from "./invalid-hook";

describe(useTotal, () => {
  it("starts at zero", () => {});
});

describe(useRows, () => { // ✗
  it("starts empty", () => {});
});
