#!/usr/bin/env node
/**
 * Captures 4 live high-DPI screenshots of Temper (https://temper.incepture.dev)
 * into temper/docs/screenshots/ using headless Chromium/Chrome/Edge on WSL/Linux/macOS.
 *
 * Usage:
 *   node scripts/capture-readme-screenshots.mjs [baseUrl]
 *   node scripts/capture-readme-screenshots.mjs https://temper.incepture.dev
 */
import { execFileSync, spawn } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const LAB_ROOT = path.resolve(__dirname, "..");
const TEMPER_ROOT = path.join(LAB_ROOT, "temper");
const SHOT_DIR = path.join(TEMPER_ROOT, "docs", "screenshots");
const BASE_URL = (process.argv[2] || "https://temper.incepture.dev").replace(/\/+$/, "");

const CANDIDATE_BROWSERS = [
  process.env.CHROME_BIN,
  "google-chrome",
  "chromium",
  "chromium-browser",
  "/mnt/c/Program Files/Google/Chrome/Application/chrome.exe",
  "/mnt/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe",
].filter(Boolean);

function findBrowser() {
  for (const bin of CANDIDATE_BROWSERS) {
    try {
      if (bin.startsWith("/") && fs.existsSync(bin)) return bin;
      execFileSync("which", [bin], { stdio: "ignore" });
      return bin;
    } catch {
      // try next
    }
  }
  throw new Error(
    "No Chromium/Chrome/Edge binary found. Set CHROME_BIN=/path/to/chrome or install chromium."
  );
}

const SHOTS = [
  { file: "01-pine-terminal.png", route: "/app", width: 1440, height: 900, label: "Pine Terminal & Liquid Glass Search" },
  { file: "02-markets-depth.png", route: "/app/markets", width: 1440, height: 900, label: "10 Verified Raydium CLMM Pools & Live Depth" },
  { file: "03-strategy-passport.png", route: "/passport/nvda-us-session-v1", width: 1440, height: 900, label: "Public Strategy Passport & Solana Memo Anchor" },
  { file: "04-risk-firewall.png", route: "/app/firewall", width: 1440, height: 900, label: "Deterministic Pre-Trade Risk Firewall" },
];

fs.mkdirSync(SHOT_DIR, { recursive: true });
const browser = findBrowser();
console.log(`Using browser: ${browser}`);
console.log(`Target URL:    ${BASE_URL}`);

for (const shot of SHOTS) {
  const outPath = path.join(SHOT_DIR, shot.file);
  const url = `${BASE_URL}${shot.route}`;
  console.log(`Capturing ${shot.file} (${url})...`);
  const args = [
    "--headless=new",
    "--no-sandbox",
    "--disable-gpu",
    `--window-size=${shot.width},${shot.height}`,
    "--force-device-scale-factor=2",
    "--hide-scrollbars",
    "--virtual-time-budget=5000",
    `--screenshot=${outPath}`,
    url,
  ];
  await new Promise((resolve, reject) => {
    const child = spawn(browser, args, { stdio: "ignore" });
    const timer = setTimeout(() => {
      child.kill("SIGKILL");
      reject(new Error(`Timed out capturing ${shot.file}`));
    }, 30_000);
    child.on("exit", (code) => {
      clearTimeout(timer);
      if (code === 0 && fs.existsSync(outPath) && fs.statSync(outPath).size > 10_000) {
        resolve();
      } else {
        reject(new Error(`Failed capturing ${shot.file} (exit=${code})`));
      }
    });
  });
  console.log(`  ✓ Saved ${outPath} (${(fs.statSync(outPath).size / 1024).toFixed(1)} KB)`);
}

console.log("\nAll 4 screenshots captured! Embed in temper/README.md with:");
console.log(`
## Screenshots

| Pine Terminal & 7-Point Gate | xStocks Markets & CLMM Depth |
| --- | --- |
| ![Pine Terminal](docs/screenshots/01-pine-terminal.png) | ![xStocks Markets](docs/screenshots/02-markets-depth.png) |

| Public Strategy Passport & Solscan Receipt | Pre-Trade Risk Firewall |
| --- | --- |
| ![Strategy Passport](docs/screenshots/03-strategy-passport.png) | ![Risk Firewall](docs/screenshots/04-risk-firewall.png) |
`);
