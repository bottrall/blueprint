import fs from "node:fs";
import path from "node:path";

import { parseSync } from "oxc-parser";

function sourceOf(filename) {
  const base = /^(?<base>.+)\.test\.tsx?$/u.exec(filename)?.groups.base;
  return (
    base &&
    // A hook's test is often a `.test.tsx` beside a `.ts`, so both extensions are tried.
    [".ts", ".tsx"]
      .map((extension) => base + extension)
      .find((candidate) => fs.existsSync(candidate))
  );
}

function exportRanks(source) {
  const { module } = parseSync(source, fs.readFileSync(source, "utf8"));
  const names = module.staticExports
    .flatMap((statement) => statement.entries)
    .map(({ exportName }) => exportName.name);
  return new Map([...new Set(names)].map((name, rank) => [name, rank]));
}

function describedName(node) {
  const [subject] = node.arguments;
  const isDescribe = node.callee.type === "Identifier" && node.callee.name === "describe";
  return isDescribe && subject?.type === "Identifier" ? subject.name : undefined;
}

function misplaced(describes) {
  return describes.flatMap((describe, position) => {
    const after = describes.slice(0, position).find((earlier) => earlier.rank > describe.rank);
    return after ? [{ describe, after }] : [];
  });
}

function message({ describe, after }, source) {
  return `describe '${describe.name}' comes after '${after.name}', but ${path.basename(source)} defines ${describe.name} first. Move it above '${after.name}'.`;
}

export default {
  meta: {
    type: "suggestion",
    docs: {
      description:
        "Require a test file's `describe(fn, …)` blocks to follow the order its colocated source exports those functions in.",
    },
  },
  create(context) {
    const source = sourceOf(context.physicalFilename ?? context.filename);
    if (!source) {
      return {};
    }
    const ranks = exportRanks(source);
    const describes = [];

    return {
      CallExpression: (node) => {
        const name = describedName(node);
        if (ranks.has(name)) {
          describes.push({ node, name, rank: ranks.get(name) });
        }
      },
      "Program:exit": () => {
        misplaced(describes).forEach((offence) => {
          context.report({ node: offence.describe.node, message: message(offence, source) });
        });
      },
    };
  },
};
