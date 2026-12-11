import type { Store } from "../stores/data";
import { escapeHtml, renderPage } from "./layout";

export function renderStoreList(stores: readonly Store[], filterValue?: string): string {
  if (stores.length === 0) {
    return renderPage({
      title: "No stores match",
      view: "empty",
      body: `<div class="empty">No stores match</div>`,
      showFilter: true,
      filterValue,
    });
  }
  const rows = stores
    .map(
      (store) =>
        `<li data-store-id="${escapeHtml(store.id)}"><strong>${escapeHtml(store.name)}</strong> <span class="city">${escapeHtml(store.city)}</span></li>`,
    )
    .join("\n");
  return renderPage({
    title: "Stores",
    view: "list",
    body: `<h1>Stores</h1>\n<ul>\n${rows}\n</ul>`,
    showFilter: true,
    filterValue,
  });
}
