export function add(items: readonly string[], item: string) {
  return [...items, item];
}

export function sorted(values: readonly number[]) {
  return values.toSorted();
}

export function collect(...items: string[]) {
  items.push("last");
  return items;
}

export function rest({ ...options }: Record<string, string>) {
  return Object.assign(options, { tagged: "yes" });
}

export function tag(target: object) {
  return Object.assign({}, target, { tagged: true });
}

export function save(store: { set: (key: string, value: string) => void }) {
  store.set("key", "value");
}

export function lookup(counts: Map<string, number>, key: string) {
  return counts.get(key);
}

export function shadowed(items: string[]) {
  return items.map((item) => {
    const items = [item];
    items.push(item);
    return items;
  });
}

export function mutateLocal(source: string[]) {
  const copy = [...source];
  copy.push("last");
  return copy;
}

export function callParameter(sort: () => void) {
  sort();
}

export function canSort(values: number[]) {
  return typeof values.sort === "function";
}

export function run(handlers: Record<string, () => void>, sort: string) {
  handlers[sort]();
}

export function reset(storage: Storage) {
  storage.clear();
}
