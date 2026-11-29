export function parseRow(line: string) {
  return line.split(",");
}

export function formatRow(cells: string[]) {
  return cells.join(",");
}

export const countRows = (rows: string[][]) => rows.length;
