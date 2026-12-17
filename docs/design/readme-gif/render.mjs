// Takes the README's animation (index.html) frame by frame and writes it as
// readme.gif next to this file. Needs Google Chrome and ffmpeg; no window opens.
//
//   node docs/design/readme-gif/render.mjs [seconds …]   with seconds: only these moments,
//                                                        as PNG files in preview/
//
// The pictures of the app in images/ come from the app itself, in English and dark:
//   settings-*, dictation-corrected, quick-action-list: public/images/guide/en in the
//     website's repository, written by scripts/guide-shots/run.sh there
//   review-*, quickaction-done: `make snapshots` in app/, build/snapshots/*-dark.png
// Replace them when a new version changes how they look or shows another version number.
import { execFileSync, spawn } from "node:child_process";
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { createServer } from "node:http";
import { tmpdir } from "node:os";
import { dirname, extname, join, normalize } from "node:path";
import { fileURLToPath } from "node:url";

const FPS = 12;
const here = dirname(fileURLToPath(import.meta.url));
const CHROME = process.env.CHROME ?? "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";
const TYPES = { ".html": "text/html", ".webp": "image/webp" };

const server = createServer((request, response) => {
  const path = normalize(new URL(request.url, "http://localhost").pathname);
  try {
    const body = readFileSync(join(here, path));
    response.writeHead(200, { "content-type": TYPES[extname(path)] ?? "application/octet-stream" }).end(body);
  } catch {
    response.writeHead(404).end();
  }
});
await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
const scratch = mkdtempSync(join(tmpdir(), "voxxloop-readme-gif-"));
const chrome = spawn(CHROME, [
  "--headless=new", "--no-first-run", "--hide-scrollbars", "--remote-debugging-port=0",
  `--user-data-dir=${join(scratch, "profile")}`, "about:blank",
]);
const exited = new Promise((resolve) => chrome.on("exit", resolve));

try {
  const browser = await new Promise((resolve, reject) => {
    let log = "";
    chrome.stderr.on("data", (data) => {
      log += data;
      const match = log.match(/ws:\/\/(\S+?)\/devtools/);
      if (match) resolve(match[1]);
    });
    chrome.on("exit", () => reject(new Error(`Chrome did not start: ${log}`)));
  });
  const target = (await (await fetch(`http://${browser}/json`)).json()).find((item) => item.type === "page");
  const socket = new WebSocket(target.webSocketDebuggerUrl);
  await new Promise((resolve) => (socket.onopen = resolve));
  const waiting = new Map();
  socket.onmessage = ({ data }) => {
    const message = JSON.parse(data);
    waiting.get(message.id)?.(message);
    waiting.delete(message.id);
  };
  let id = 0;
  const send = async (method, params = {}) => {
    const answer = await new Promise((resolve) => {
      waiting.set(++id, resolve);
      socket.send(JSON.stringify({ id, method, params }));
    });
    if (answer.error) throw new Error(`${method}: ${answer.error.message}`);
    return answer.result;
  };
  const evaluate = async (expression) =>
    (await send("Runtime.evaluate", { expression, returnByValue: true, awaitPromise: true })).result.value;

  await send("Emulation.setDeviceMetricsOverride", { width: 1600, height: 900, deviceScaleFactor: 1, mobile: false });
  await send("Page.navigate", { url: `http://127.0.0.1:${server.address().port}/index.html?still` });
  let duration;
  for (let tries = 0; !duration; tries += 1) {
    if (tries > 100) throw new Error("The page did not load; is a picture missing in images/?");
    await new Promise((resolve) => setTimeout(resolve, 100));
    duration = await evaluate("window.animation?.duration");
  }
  const take = async (seconds, file) => {
    await evaluate(`animation.draw(${seconds}); new Promise((done) => requestAnimationFrame(() => requestAnimationFrame(done)))`);
    const { data } = await send("Page.captureScreenshot", { format: "png" });
    writeFileSync(file, Buffer.from(data, "base64"));
  };

  const moments = process.argv.slice(2).map(Number);
  if (moments.length) {
    mkdirSync(join(here, "preview"), { recursive: true });
    for (const moment of moments) await take(moment, join(here, "preview", `${moment}.png`));
  } else {
    const frames = Math.round(duration * FPS);
    for (let frame = 0; frame < frames; frame += 1) {
      await take(frame / FPS, join(scratch, `${String(frame).padStart(4, "0")}.png`));
    }
    execFileSync("ffmpeg", [
      "-v", "error", "-y", "-framerate", String(FPS), "-i", join(scratch, "%04d.png"), "-filter_complex",
      "split[a][b];[a]palettegen=max_colors=256:stats_mode=full[p];[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle",
      join(here, "readme.gif"),
    ]);
    console.log(`${frames} frames, ${duration} s, ${(readFileSync(join(here, "readme.gif")).length / 1e6).toFixed(1)} MB`);
  }
  socket.close();
} finally {
  chrome.kill();
  await exited;
  server.close();
  rmSync(scratch, { recursive: true, force: true });
}
