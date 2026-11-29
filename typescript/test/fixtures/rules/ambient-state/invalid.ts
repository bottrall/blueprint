export const startedAt = Date.now(); // ✗

export function roll() {
  return Math.random(); // ✗
}

export function stamp(label: string) {
  return `${label} at ${new Date().toISOString()}`; // ✗
}

export function today() {
  return new Date; // ✗
}

export function apiUrl() {
  return process.env.API_URL; // ✗
}

export function token() {
  return process.env["TOKEN"]; // ✗
}

export function timeout(options: { now?: number }) {
  const { now = Date.now() } = options; // ✗
  return now;
}

export function later(delay = 0) {
  return () => Date.now() + delay; // ✗
}
