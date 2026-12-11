import { spawn, spawnSync, type ChildProcess } from "node:child_process";
import { closeSync, copyFileSync, mkdirSync, mkdtempSync, openSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import path from "node:path";
import ffmpegPath from "ffmpeg-static";
import { chromium } from "playwright";
import { scenarios, type Scenario, type Step } from "./scenarios";

const repoRoot = path.resolve(__dirname, "..");
const sleep = (ms: number) => new Promise((resolve) => setTimeout(resolve, ms));

function parseArgs(argv: string[]): { scenario?: string; baseUrl: string; list: boolean } {
  const args = { baseUrl: "http://localhost:3000", list: false } as {
    scenario?: string;
    baseUrl: string;
    list: boolean;
  };
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    if (arg === "--list") args.list = true;
    else if (arg === "--scenario") args.scenario = argv[++i];
    else if (arg === "--base-url") args.baseUrl = argv[++i] ?? args.baseUrl;
  }
  return args;
}

async function isHealthy(baseUrl: string): Promise<boolean> {
  try {
    const res = await fetch(new URL("/healthz", baseUrl), { signal: AbortSignal.timeout(2000) });
    return res.ok;
  } catch {
    return false;
  }
}

async function stopServer(child: ChildProcess): Promise<void> {
  if (child.exitCode !== null || child.signalCode !== null) return;
  const exited = new Promise<void>((resolve) => child.once("exit", () => resolve()));
  child.kill("SIGTERM");
  await Promise.race([exited, sleep(5000)]);
  if (child.exitCode === null && child.signalCode === null) child.kill("SIGKILL");
}

async function startServerIfNeeded(baseUrl: string, workDir: string): Promise<ChildProcess | null> {
  if (await isHealthy(baseUrl)) return null;
  const url = new URL(baseUrl);
  if (url.hostname !== "localhost" && url.hostname !== "127.0.0.1") {
    console.error(`Could not start the app on ${baseUrl}`);
    process.exit(1);
  }
  const log = openSync(path.join(workDir, "server.log"), "a");
  const child = spawn(path.join(repoRoot, "node_modules", ".bin", "tsx"), ["src/server.ts"], {
    cwd: repoRoot,
    env: { ...process.env, PORT: url.port || "80" },
    stdio: ["ignore", log, log],
  });
  closeSync(log);
  for (let i = 0; i < 30; i++) {
    if (await isHealthy(baseUrl)) return child;
    if (child.exitCode !== null) break;
    await sleep(1000);
  }
  await stopServer(child);
  console.error(`Could not start the app on ${baseUrl}`);
  process.exit(1);
}

async function runStep(page: import("playwright").Page, baseUrl: string, step: Step): Promise<void> {
  switch (step.kind) {
    case "goto":
      await page.goto(new URL(step.path, baseUrl).toString());
      break;
    case "fill":
      await page.fill(step.selector, step.value);
      break;
    case "click":
      await page.click(step.selector);
      break;
    case "pause":
      await page.waitForTimeout(step.ms);
      break;
  }
}

function timestamp(): string {
  const d = new Date();
  const p = (n: number) => String(n).padStart(2, "0");
  return `${d.getFullYear()}${p(d.getMonth() + 1)}${p(d.getDate())}-${p(d.getHours())}${p(d.getMinutes())}${p(d.getSeconds())}`;
}

function durationSeconds(file: string): string {
  const result = spawnSync(ffmpegPath as string, ["-i", file], { encoding: "utf8" });
  const match = /Duration: (\d+):(\d+):(\d+(?:\.\d+)?)/.exec(result.stderr);
  if (!match) return "0.0";
  return (Number(match[1]) * 3600 + Number(match[2]) * 60 + Number(match[3])).toFixed(1);
}

async function record(scenario: Scenario, baseUrl: string): Promise<void> {
  const workDir = mkdtempSync(path.join(tmpdir(), "record-"));
  const server = await startServerIfNeeded(baseUrl, workDir);
  try {
    const browser = await chromium.launch();
    const context = await browser.newContext({
      viewport: { width: 1280, height: 720 },
      recordVideo: { dir: workDir, size: { width: 1280, height: 720 } },
    });
    const startedAt = Date.now();
    const page = await context.newPage();
    const video = page.video();
    for (const step of scenario.steps) await runStep(page, baseUrl, step);
    const remaining = scenario.totalMs - (Date.now() - startedAt);
    if (remaining > 0) await page.waitForTimeout(remaining);
    await context.close();
    await browser.close();
    const webm = await video!.path();

    mkdirSync(path.join(repoRoot, "recordings"), { recursive: true });
    const relative = path.join("recordings", `${scenario.name}-${timestamp()}.mp4`);
    const out = path.join(repoRoot, relative);
    const staged = path.join(workDir, "out.mp4");
    const convert = spawnSync(
      ffmpegPath as string,
      ["-y", "-i", webm, "-t", "15", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-movflags", "+faststart", "-an", staged],
      { encoding: "utf8" },
    );
    rmSync(webm, { force: true });
    if (convert.status !== 0) {
      console.error(convert.stderr);
      console.error("Conversion failed");
      process.exitCode = 1;
      return;
    }
    copyFileSync(staged, out);
    console.log(`Saved ${relative} (${durationSeconds(out)} s)`);
  } finally {
    if (server) await stopServer(server);
    rmSync(workDir, { recursive: true, force: true });
  }
}

async function main(): Promise<void> {
  const args = parseArgs(process.argv.slice(2));
  if (args.list) {
    for (const s of scenarios) console.log(`${s.name}  ${s.description}`);
    return;
  }
  const scenario = scenarios.find((s) => s.name === args.scenario);
  if (!scenario) {
    console.error(`Unknown scenario "${args.scenario ?? ""}". Valid scenarios:`);
    for (const s of scenarios) console.error(`  ${s.name}`);
    process.exit(2);
  }
  await record(scenario, args.baseUrl);
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
