import type { PathLike } from "node:fs";
import { readFileSync } from "node:fs";

export function parse(text: string): any {
  return JSON.parse(text) as unknown;
}

export function load(file: PathLike) {
  return readFileSync(file, "utf8");
}

// @ts-expect-error the fixture assigns a number to a string
export const label: string = 1;

export function stringify(value: unknown) {
  return JSON.stringify(value);
}
