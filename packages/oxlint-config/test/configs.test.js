import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import path from "node:path";
import { describe, it } from "node:test";

import plugin from "../plugin/index.js";
import { packageRoot, runOxlint } from "./support/oxlint.js";

const consumersRoot = path.join(packageRoot, "test", "fixtures", "consumers");

function lintConsumer(name) {
  const cwd = path.join(consumersRoot, name);
  return runOxlint({ cwd, config: path.join(cwd, "oxlintrc.json"), targets: ["."] });
}

function rulesIn(diagnostics, file) {
  return new Set(
    diagnostics.filter((diagnostic) => diagnostic.file === file).map(({ rule }) => rule),
  );
}

function readConfig(name) {
  return JSON.parse(readFileSync(path.join(packageRoot, "oxlint", name), "utf8"));
}

function configuredRules(config) {
  return [
    ...Object.keys(config.rules ?? {}),
    ...(config.overrides ?? []).flatMap((override) => Object.keys(override.rules ?? {})),
  ];
}

describe("oxlint/base.json, extended by a plain consumer", () => {
  const diagnostics = lintConsumer("base");

  it("applies the universal bottrall rules", () => {
    assert.deepEqual(
      ["ambient-state", "no-comments", "no-inheritance", "no-screaming-case"]
        .map((rule) => `bottrall(${rule})`)
        .filter((rule) => !rulesIn(diagnostics, "tool.js").has(rule)),
      [],
    );
  });

  it("applies the bottrall TypeScript rules to TypeScript files", () => {
    assert.deepEqual(
      ["bottrall(no-explicit-return-types)", "bottrall(no-type-casts)"].filter(
        (rule) => !rulesIn(diagnostics, "typed.ts").has(rule),
      ),
      [],
    );
  });

  it("orders a unit test's describes by its source's exports", () => {
    assert.ok(rulesIn(diagnostics, "typed.test.ts").has("bottrall(test-order)"));
  });
});

describe("oxlint/app.json, extended by a Preact app consumer", () => {
  const diagnostics = lintConsumer("app");

  it("requires colocated tests inside the consumer's source override", () => {
    assert.ok(rulesIn(diagnostics, "src/untested.ts").has("bottrall(require-colocated-test)"));
  });

  it("flags class values Tailwind lint cannot see", () => {
    assert.ok(rulesIn(diagnostics, "src/badge.tsx").has("bottrall(no-unlintable-classes)"));
  });
});

describe("the shipped configs", () => {
  it("only name bottrall rules the plugin defines", () => {
    assert.deepEqual(
      [...configuredRules(readConfig("base.json")), ...configuredRules(readConfig("app.json"))]
        .filter((rule) => rule.startsWith("bottrall/"))
        .filter((rule) => !Object.hasOwn(plugin.rules, rule.slice("bottrall/".length))),
      [],
    );
  });

  it("give every better-tailwindcss rule but class order the same selectors", () => {
    const { rules } = readConfig("app.json");
    const selectorSets = Object.entries(rules)
      .filter(([rule]) => rule.startsWith("better-tailwindcss/"))
      .filter(([rule]) => rule !== "better-tailwindcss/enforce-consistent-class-order")
      .map(([, setting]) => JSON.stringify(setting[1]?.selectors));
    assert.equal(new Set(selectorSets).size, 1);
  });
});
