import { endsWithPath } from "../paths.js";

const message =
  "Process-wide state is a collaborator: read it at the entry point and pass it in as a parameter (its default value may read it).";

const functionTypes = new Set([
  "FunctionDeclaration",
  "FunctionExpression",
  "ArrowFunctionExpression",
]);

// A tool loads its config file itself, so the file is an entry point.
const configFile = /\.config\.[cm]?[jt]s$/u;

function isMember(node, object, property) {
  return (
    node.type === "MemberExpression" &&
    !node.computed &&
    node.object.type === "Identifier" &&
    node.object.name === object &&
    node.property.name === property
  );
}

function isInParameters(node) {
  const { parent } = node;
  if (!parent) {
    return false;
  }
  // The only calls or member reads a function's params can hold are default values.
  if (functionTypes.has(parent.type) && parent.params.includes(node)) {
    return true;
  }
  return isInParameters(parent);
}

export default {
  meta: {
    type: "suggestion",
    docs: {
      description:
        "Disallow reading process-wide state (the clock, randomness, process.env) outside an entry point: inject it.",
    },
    schema: [
      {
        type: "object",
        properties: { entryPoints: { type: "array", items: { type: "string" } } },
        additionalProperties: false,
      },
    ],
  },
  create(context) {
    const filename = context.physicalFilename ?? context.filename;
    const entryPoints = context.options[0]?.entryPoints ?? [];
    if (configFile.test(filename) || endsWithPath(filename, entryPoints)) {
      return {};
    }

    function check(node) {
      if (!isInParameters(node)) {
        context.report({ node, message });
      }
    }

    return {
      CallExpression: (node) => {
        if (isMember(node.callee, "Date", "now") || isMember(node.callee, "Math", "random")) {
          check(node);
        }
      },
      NewExpression: (node) => {
        if (
          node.callee.type === "Identifier" &&
          node.callee.name === "Date" &&
          node.arguments.length === 0
        ) {
          check(node);
        }
      },
      MemberExpression: (node) => {
        if (isMember(node, "process", "env")) {
          check(node);
        }
      },
    };
  },
};
