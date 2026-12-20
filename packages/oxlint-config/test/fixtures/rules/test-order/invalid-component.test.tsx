import { describe, it } from "vitest";

import { Footer, Header } from "./invalid-component";

describe(Footer, () => {
  it("renders", () => {});
});

describe(Header, () => { // ✗
  it("renders", () => {});
});
