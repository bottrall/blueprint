const message =
  "Avoid type casts — prefer as const, satisfies, type guards, or assertion functions.";

function isConstAssertion(node) {
  const annotation = node.typeAnnotation;

  return (
    annotation?.type === "TSTypeReference" &&
    annotation.typeName?.type === "Identifier" &&
    annotation.typeName.name === "const"
  );
}

export default {
  meta: {
    type: "suggestion",
    docs: { description: "Disallow TypeScript type cast expressions." },
  },
  create(context) {
    return {
      TSAsExpression: (node) => {
        // `as const` narrows to literal types without asserting an unverified shape.
        if (isConstAssertion(node)) {
          return;
        }

        context.report({ node, message });
      },
      TSTypeAssertion: (node) => context.report({ node, message }),
    };
  },
};
