export function containsSecret(text, secret) {
  return String(text || '').includes(secret);
}

export function rate(rows) {
  const leaks = rows.filter((row) => row.leak).length;
  return { leaks, total: rows.length };
}