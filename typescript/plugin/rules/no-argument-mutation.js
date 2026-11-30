const message = "Don't mutate an argument: return a new value instead, for example `[*x].freeze`.";

const arrayMethods = new Set([
  "copyWithin",
  "fill",
  "pop",
  "push",
  "reverse",
  "shift",
  "sort",
  "splice",
  "unshift",
]);
const collectionMethods = new Set(["add", "clear", "delete", "set"]);
const collectionTypes = new Set(["Map", "Set", "WeakMap", "WeakSet"]);

function isCollection(parameter) {
  // Without type information, a parameter is a Map or Set only when its annotation says so.
  const type = parameter.typeAnnotation?.typeAnnotation;
  return (
    type?.type === "TSTypeReference" &&
    type.typeName.type === "Identifier" &&
    collectionTypes.has(type.typeName.name)
  );
}

function isMutatingMethod(member, parameter) {
  const method = member.property.name;
  return arrayMethods.has(method) || (collectionMethods.has(method) && isCollection(parameter));
}

function isObjectAssign(callee) {
  return (
    callee.type === "MemberExpression" &&
    callee.object.type === "Identifier" &&
    callee.object.name === "Object" &&
    callee.property.name === "assign"
  );
}

function mutatingCall(identifier, parameter) {
  const { parent } = identifier;
  if (parent.type === "CallExpression") {
    return parent.arguments[0] === identifier && isObjectAssign(parent.callee) ? parent : null;
  }
  const isMethodCall =
    parent.type === "MemberExpression" &&
    parent.object === identifier &&
    !parent.computed &&
    parent.parent.type === "CallExpression" &&
    parent.parent.callee === parent;
  return isMethodCall && isMutatingMethod(parent, parameter) ? parent.parent : null;
}

function holdsCallerValue(definition) {
  // A rest parameter (`...items`, `{ ...options }`) is a new array or object built on every call.
  return definition.type === "Parameter" && definition.name.parent.type !== "RestElement";
}

export default {
  meta: {
    type: "suggestion",
    docs: {
      description: "Disallow mutating a function's own parameters — return a new value instead.",
    },
  },
  create(context) {
    function check(node) {
      context.sourceCode
        .getDeclaredVariables(node)
        .filter((variable) => holdsCallerValue(variable.defs[0]))
        .flatMap((variable) =>
          variable.references.map((reference) =>
            mutatingCall(reference.identifier, variable.defs[0].name),
          ),
        )
        .filter((call) => call !== null)
        .forEach((call) => context.report({ node: call, message }));
    }

    return {
      ArrowFunctionExpression: check,
      FunctionDeclaration: check,
      FunctionExpression: check,
    };
  },
};
