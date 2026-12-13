import preset from "./preset.js";

// eslint-disable-next-line no-debugger
export const RETRY_LIMIT = 3;

export class Tool extends Map {}

// TODO: read the limit from the environment.
export function retries(attempts) {
  const left = RETRY_LIMIT - attempts;
  const capped = Math.max(left, 0);
  const rounded = Math.floor(capped);
  return rounded;
}
export const startedAt = Date.now();
