export function add(items: string[], item: string) {
  items.push(item); // ✗
  return items;
}

export function drain(queue: number[]) {
  queue.pop(); // ✗
  queue.shift(); // ✗
  queue.unshift(0); // ✗
  queue.splice(0, 1); // ✗
  queue.fill(0); // ✗
  queue.copyWithin(0, 1); // ✗
}

export const ordered = (values: number[]) => values.sort(); // ✗

export const reversed = function (values: number[]) {
  return values.reverse(); // ✗
};

export function append(items: string[] = []) {
  items.push("last"); // ✗
}

export function appendTo({ items }: { items: string[] }) {
  items.push("last"); // ✗
}

export function appendMaybe(items?: string[]) {
  items?.push("last"); // ✗
}

export function count(counts: Map<string, number>, key: string) {
  counts.set(key, 1); // ✗
  counts.delete(key); // ✗
  counts.clear(); // ✗
}

export function mark(seen: Set<string>, key: string) {
  seen.add(key); // ✗
}

export function tag(target: object) {
  return Object.assign(target, { tagged: true }); // ✗
}

export function addLater(items: string[]) {
  return () => items.push("later"); // ✗
}

export class Basket {
  fill(items: string[]) {
    items.push("apple"); // ✗
  }
}
