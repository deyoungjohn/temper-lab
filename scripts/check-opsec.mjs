import fs from "node:fs";
import path from "node:path";

const root = process.cwd();

const BANNED_PATTERNS = [
  new RegExp(["long", "\\s*-?", "tail"].join(""), "i"),
  new RegExp(["coin", "gecko"].join(""), "i"),
  new RegExp(["gecko", "terminal"].join(""), "i"),
  new RegExp(["super", "team"].join(""), "i"),
  new RegExp(["hack", "athon"].join(""), "i"),
  new RegExp(["build", "athon"].join(""), "i"),
  new RegExp(["\\bboun", "ty\\b"].join(""), "i"),
  new RegExp(["\\bpri", "ze\\b"].join(""), "i"),
  new RegExp(["\\bjudg", "(?:e|es|ing)\\b"].join(""), "i"),
  new RegExp(["\\bsub", "mission(?:s)?\\b"].join(""), "i"),
  new RegExp(["disqualif", "ication"].join(""), "i"),
  new RegExp(["cg_pro", "_api_key"].join(""), "i"),
  new RegExp(["x-cg-", "pro"].join(""), "i"),
];

const SKIP_DIRS = new Set([".git", "temper", "bundles", "worktrees", "node_modules"]);

function walkFiles(dir) {
  const out = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    if (SKIP_DIRS.has(entry.name)) continue;
    const fullPath = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      out.push(...walkFiles(fullPath));
    } else if (entry.isFile()) {
      out.push(fullPath);
    }
  }
  return out;
}

const violations = [];
for (const filePath of walkFiles(root)) {
  const rel = path.relative(root, filePath);
  for (const pattern of BANNED_PATTERNS) {
    if (pattern.test(rel)) {
      violations.push(`${rel} (path matches ${pattern})`);
    }
  }
  const content = fs.readFileSync(filePath, "utf8");
  const lines = content.split(/\r?\n/);
  for (let i = 0; i < lines.length; i++) {
    for (const pattern of BANNED_PATTERNS) {
      if (pattern.test(lines[i])) {
        violations.push(`${rel}:${i + 1} (matches ${pattern})`);
      }
    }
  }
}

if (violations.length > 0) {
  console.error("OpSec keyword check failed:\n" + violations.join("\n"));
  process.exit(1);
}

console.log("OpSec keyword check passed (0 violations).");
