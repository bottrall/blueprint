// Hey-api crashes on TypeScript 7, so this gives it a copy of 6:
// https://github.com/hey-api/hey-api/issues/4235
export const hooks = {
  readPackage: (pkg) =>
    pkg.name === "@hey-api/openapi-ts"
      ? {
          ...pkg,
          peerDependencies: {},
          dependencies: { ...pkg.dependencies, typescript: "^6.0.3" },
        }
      : pkg,
};
