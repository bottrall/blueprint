const message = "Do not annotate function return types — let them be inferred.";

function isTypeGuard(annotation) {
  return annotation.type === "TSTypePredicate";
}

function check(context, node) {
  const annotation = node.returnType?.typeAnnotation;

  if (!annotation || isTypeGuard(annotation)) {
    return;
  }

  context.report({ node: node.returnType, message });
}

export default {
  meta: {
    type: "suggestion",
    docs: { description: "Disallow explicit function return type annotations." },
  },
  create(context) {
    return {
      FunctionDeclaration: (node) => check(context, node),
      FunctionExpression: (node) => check(context, node),
      ArrowFunctionExpression: (node) => check(context, node),
    };
  },
};
