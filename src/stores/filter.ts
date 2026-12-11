import { stores, type Store } from "./data";

const position = (store: Store, term: string) => store.name.toLowerCase().indexOf(term);

// The store whose name matches earliest comes first.
export function filterStores(query: string): Store[] {
  const term = query.trim().toLowerCase();
  const matches = stores.filter((store) => position(store, term) >= 0);
  const best = matches.reduce((a, b) => (position(b, term) < position(a, term) ? b : a));
  return [best, ...matches.filter((store) => store !== best)];
}
