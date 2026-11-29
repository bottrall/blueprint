export function stamp(label: string, now = Date.now()) {
  return `${label} at ${now}`;
}

export const roll = (random = Math.random()) => random;

export function apiUrl({ url = process.env.API_URL } = {}) {
  return url;
}

export class Clock {
  constructor(private readonly today = new Date()) {}

  year() {
    return this.today.getFullYear();
  }
}

export function parse(text: string, clock: { now: () => number }) {
  return [new Date(0), Date.parse(text), clock.now()];
}

export function page() {
  return [window.location.href, document.title];
}

export const lookup = (key: "now") => Date[key]();

export const cache = () => new Map();
