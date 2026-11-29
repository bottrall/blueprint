import assert from "node:assert/strict";
import { describe, it } from "node:test";

import plugin from "../plugin/index.js";

describe("plugin", () => {
  it("is named bottrall", () => {
    assert.equal(plugin.meta.name, "bottrall");
  });

  it("defines the thirteen shared rules", () => {
    assert.deepEqual(Object.keys(plugin.rules).toSorted(), [
      "ambient-state",
      "header-comment",
      "no-argument-mutation",
      "no-explicit-return-types",
      "no-history-comments",
      "no-inheritance",
      "no-screaming-case",
      "no-test-comments",
      "no-type-casts",
      "no-unlintable-classes",
      "require-colocated-test",
      "require-disable-description",
      "test-order",
    ]);
  });
});
