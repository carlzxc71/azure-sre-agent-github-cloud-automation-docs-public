export function escapeHtml(value: string): string {
  return value
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#39;");
}

export type PageOptions = {
  title: string;
  view: "list" | "empty" | "error";
  body: string;
  showFilter: boolean;
  filterValue?: string;
};

const css = `
  body { margin: 0; font-family: system-ui, sans-serif; color: #1c1c1c; background: #f7f7f2; }
  body.error { background: #8b0000; color: #fff; min-height: 100vh; }
  main { max-width: 48rem; margin: 0 auto; padding: 2rem 1rem; }
  body.error main { text-align: center; padding-top: 20vh; }
  form { display: flex; gap: 0.5rem; margin-bottom: 1.5rem; }
  input { flex: 1; padding: 0.5rem; font-size: 1rem; }
  button { padding: 0.5rem 1rem; font-size: 1rem; cursor: pointer; }
  ul { list-style: none; padding: 0; }
  li { padding: 0.75rem 0; border-bottom: 1px solid #d8d8cf; }
  .city { color: #5a5a52; }
  .empty { background: #f5b301; padding: 1.5rem; border-radius: 0.5rem; font-size: 1.25rem; }
`;

export function renderPage(options: PageOptions): string {
  const filter = options.showFilter
    ? `<form method="get" action="/stores">
  <input name="q" id="q" value="${escapeHtml(options.filterValue ?? "")}">
  <button type="submit" id="filter-submit">Filter</button>
</form>`
    : "";
  return `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${escapeHtml(options.title)}</title>
<style>${css}</style>
</head>
<body class="${options.view === "error" ? "error" : "light"}">
<main data-view="${options.view}">
${filter}
${options.body}
</main>
</body>
</html>
`;
}
