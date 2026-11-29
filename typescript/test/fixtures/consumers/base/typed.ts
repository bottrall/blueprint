import type { PathLike } from "node:fs";
import { readFileSync } from "node:fs";

export function parse(text: string): any {
  return JSON.parse(text) as unknown;
}

export function load(file: PathLike) {
  return readFileSync(file, "utf8");
}

export function stringify(value: unknown) {
  return JSON.stringify(value);
}
