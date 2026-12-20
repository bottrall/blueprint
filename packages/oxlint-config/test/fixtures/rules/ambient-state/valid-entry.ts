export function main() {
  return process.env.API_URL ?? String(Date.now());
}
