import { escapeHtml, renderPage } from "./layout";

export function renderErrorPage(referenceId: string): string {
  return renderPage({
    title: "Something went wrong",
    view: "error",
    body: `<h1 style="font-size: 5rem; color: #fff; margin: 0 0 1rem;">Something went wrong</h1>
<p>Reference: <span data-ref>${escapeHtml(referenceId)}</span></p>`,
    showFilter: false,
  });
}
