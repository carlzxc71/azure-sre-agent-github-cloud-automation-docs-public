import request from "supertest";
import { createApp } from "../src/app";

const app = createApp();

const count = (html: string, needle: string) => html.split(needle).length - 1;

describe("store app", () => {
  it("lists every store on the home page", async () => {
    const res = await request(app).get("/");
    expect(res.status).toBe(200);
    expect(res.text).toContain('data-view="list"');
    expect(count(res.text, "data-store-id=")).toBe(12);
  });

  it("filters by a partial name and keeps the value in the input", async () => {
    const res = await request(app).get("/stores?q=kaffe");
    expect(res.status).toBe(200);
    expect(res.text).toContain('data-view="list"');
    expect(count(res.text, "data-store-id=")).toBe(2);
    expect(res.text).toContain('value="kaffe"');
  });

  it("ignores letter case", async () => {
    const lower = await request(app).get("/stores?q=kaffe");
    const upper = await request(app).get("/stores?q=KAFFE");
    expect(upper.status).toBe(200);
    expect(count(upper.text, "data-store-id=")).toBe(count(lower.text, "data-store-id="));
  });

  it.each(["/stores?q=", "/stores", "/stores?q=%20%20%20", "/stores?q=%09"])(
    "lists every store for %s",
    async (path) => {
      const res = await request(app).get(path);
      expect(res.status).toBe(200);
      expect(res.text).toContain('data-view="list"');
      expect(count(res.text, "data-store-id=")).toBe(12);
    },
  );

  it("answers the health check", async () => {
    const res = await request(app).get("/healthz");
    expect(res.status).toBe(200);
    expect(res.headers["content-type"]).toContain("text/plain");
    expect(res.text).toBe("ok");
  });

  it("returns 404 for unknown paths", async () => {
    const res = await request(app).get("/nope");
    expect(res.status).toBe(404);
  });

  it("serves no script tags", async () => {
    for (const path of ["/", "/stores?q=kaffe", "/nope"]) {
      const res = await request(app).get(path);
      expect(res.text).not.toContain("<script");
    }
  });
});
