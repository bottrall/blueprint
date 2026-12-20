export function endsWithPath(filename, suffixes) {
  return suffixes.some((suffix) => filename === suffix || filename.endsWith(`/${suffix}`));
}
