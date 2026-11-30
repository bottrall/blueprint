import { isProse, refactorHint } from "../prose-comments.js";

// Bottrall/HeaderComment's message without its rbs-inline clause, which only Ruby has.
const message = `Put the why at the line it explains. A why about the whole method goes on the first line inside it, not above it. ${refactorHint}`;

const typeWrappers = new Set([
  "TSAsExpression",
  "TSNonNullExpression",
  "TSSatisfiesExpression",
  "TSTypeAssertion",
]);
const holderTypes = new Set([
  "ExportDefaultDeclaration",
  "MethodDefinition",
  "Property",
  "PropertyDefinition",
]);

function withExport(node) {
  return node.parent.type.startsWith("Export") ? node.parent : node;
}

function unwrapped(node) {
  return typeWrappers.has(node.parent.type) ? unwrapped(node.parent) : node;
}

function definitionOf(fn) {
  if (fn.type === "FunctionDeclaration") {
    return withExport(fn);
  }
  const value = unwrapped(fn);
  if (value.parent.type === "VariableDeclarator") {
    return withExport(value.parent.parent);
  }
  return holderTypes.has(value.parent.type) ? value.parent : undefined;
}

function headerAbove(comments, line) {
  const above = comments.find((comment) => comment.loc.end.line === line - 1);
  return above ? [...headerAbove(comments, above.loc.start.line), above] : [];
}

function startsLine(sourceCode, comment) {
  return (
    sourceCode.lines[comment.loc.start.line - 1].slice(0, comment.loc.start.column).trim() === ""
  );
}

export default {
  meta: {
    type: "suggestion",
    docs: {
      description: "Disallow a prose comment directly above a function.",
    },
  },
  create(context) {
    function check(fn) {
      const definition = definitionOf(fn);
      if (!definition) {
        return;
      }
      const { sourceCode } = context;
      const leading = sourceCode
        .getCommentsBefore(definition)
        .filter((comment) => startsLine(sourceCode, comment));
      const prose = headerAbove(leading, definition.loc.start.line).filter((comment) =>
        isProse(comment),
      );
      if (prose.length > 0) {
        context.report({ loc: { start: prose[0].loc.start, end: prose.at(-1).loc.end }, message });
      }
    }

    return {
      FunctionDeclaration: check,
      FunctionExpression: check,
      ArrowFunctionExpression: check,
    };
  },
};
