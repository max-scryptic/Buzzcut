/** Random numbers from 0 to 1 that repeat for a seed, so the server and the browser draw the same thing. */
export function seededRandom(seed: number) {
  let n = seed
  return () => (n = (n * 48271) % 2147483647) / 2147483647
}
