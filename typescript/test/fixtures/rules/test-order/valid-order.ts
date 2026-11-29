function trim(cell: string) {
  return cell.trim();
}

export function parseRow(line: string) {
  return line.split(",").map((cell) => trim(cell));
}

export { trim };
