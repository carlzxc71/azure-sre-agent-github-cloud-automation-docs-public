import { randomUUID } from "node:crypto";
import express from "express";
import { SpanStatusCode, trace } from "@opentelemetry/api";
import { stores } from "./stores/data";
import { filterStores } from "./stores/filter";
import { renderErrorPage } from "./views/errorPage";
import { renderStoreList } from "./views/storeList";

const html = "text/html; charset=utf-8";

export function createApp(): express.Express {
  const app = express();

  app.get("/", (_req, res) => {
    res.status(200).type(html).send(renderStoreList(stores));
  });

  app.get("/stores", (req, res) => {
    const q = typeof req.query.q === "string" ? req.query.q : "";
    res.status(200).type(html).send(renderStoreList(filterStores(q), q));
  });

  app.get("/healthz", (_req, res) => {
    res.status(200).type("text/plain").send("ok");
  });

  app.use((_req, res) => {
    res
      .status(404)
      .type(html)
      .send(`<!doctype html><html lang="en"><head><meta charset="utf-8"><title>Not found</title></head><body><p>Page not found. <a href="/">Back to the store list</a></p></body></html>`);
  });

  app.use(
    (err: unknown, _req: express.Request, res: express.Response, next: express.NextFunction) => {
      if (res.headersSent) {
        next(err);
        return;
      }
      const error = err instanceof Error ? err : new Error(String(err));
      const span = trace.getActiveSpan();
      span?.recordException(error);
      span?.setStatus({ code: SpanStatusCode.ERROR });
      const spanContext = span?.spanContext();
      const referenceId =
        spanContext && trace.isSpanContextValid(spanContext) ? spanContext.traceId : randomUUID();
      console.error(`${referenceId} ${error.message}`);
      res.status(500).type(html).send(renderErrorPage(referenceId));
    },
  );

  return app;
}
