import assert from "node:assert/strict";
import { describe, it } from "node:test";

import { isProse } from "../plugin/prose-comments.js";

function line(value) {
  return { type: "Line", value };
}

describe("isProse", () => {
  it("leaves out a shebang", () => {
    assert.equal(isProse({ type: "Shebang", value: "/usr/bin/env node" }), false);
  });

  it("leaves out an empty comment", () => {
    assert.equal(isProse(line("")), false);
  });

  it("leaves out a pragma", () => {
    assert.equal(isProse(line(" @ts-expect-error the fixture passes a number")), false);
  });

  it("leaves out a JSDoc annotation", () => {
    assert.equal(isProse({ type: "Block", value: "*\n * @type {string}\n " }), false);
  });

  ["oxlint-disable-next-line no-console -- demo", "eslint-enable"].forEach((directive) => {
    it(`leaves out ${directive}`, () => {
      assert.equal(isProse(line(` ${directive}`)), false);
    });
  });

  ["v8", "c8", "istanbul"].forEach((tool) => {
    it(`leaves out a ${tool} coverage directive`, () => {
      assert.equal(isProse(line(` ${tool} ignore next`)), false);
    });
  });

  it("leaves out a prettier-ignore directive", () => {
    assert.equal(isProse(line(" prettier-ignore")), false);
  });

  it("leaves out a triple-slash reference", () => {
    assert.equal(isProse(line('/ <reference types="vite/client" />')), false);
  });

  it("keeps a prose comment", () => {
    assert.equal(isProse(line(" The API rejects an empty list.")), true);
  });

  it("keeps a prose JSDoc comment", () => {
    assert.equal(
      isProse({ type: "Block", value: "*\n * The API rejects an empty list.\n " }),
      true,
    );
  });
});
