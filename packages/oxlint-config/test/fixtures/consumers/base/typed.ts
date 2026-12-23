export function parse(text: string): unknown {
  return JSON.parse(text) as unknown;
}

export function stringify(value: unknown) {
  return JSON.stringify(value);
}
