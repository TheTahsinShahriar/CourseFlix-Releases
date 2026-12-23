// Finds the newest version and what changed in it, and writes the list that the apps read.
//   node release.mjs plan <folder with the source> <last apps.json>
//   node release.mjs list <folder with the files> <address of the release>
import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import path from "node:path";
import { pathToFileURL } from "node:url";

/** Where each app comes from. The one for TVs is the one for phones with changes. */
const FOLDERS = {
  "Android": ["android", ":(exclude)android/app/src/tv"],
  "Android TV": ["android"],
  "Windows": ["windows"],
  "the terminal": ["cli"],
};

/** The apps compare this number. */
export function codeOf(version) {
  const [major, minor, patch] = version.split(".").map(Number);
  return major * 10000 + minor * 100 + patch;
}

/** Names the apps that changed, and nothing else, because the commits behind them are private. */
export function notesOf(apps) {
  return `This version updates CourseFlix for ${new Intl.ListFormat("en-GB").format(apps)}. Installed apps update themselves.`;
}

function plan([main, lastFile]) {
  const git = (...args) => execFileSync("git", ["-C", main, ...args], { encoding: "utf8" }).trim();
  const last = existsSync(lastFile) ? JSON.parse(readFileSync(lastFile, "utf8")) : null;
  const [tag] = git("tag", "--list", "v*", "--sort=-version:refname").split("\n");
  if (!tag) throw new Error("There is no version yet.");
  const version = tag.slice(1);
  // Only what is in the apps. The site changes without a release
  const changed = Object.keys(FOLDERS).filter((app) => !last || git("log", "--format=%H", `${last.commit}..${tag}`, "--", ...FOLDERS[app]) !== "");
  const isNew = changed.length > 0 && (!last || codeOf(version) > last.code);
  if (!isNew) console.error(`The apps did not change since ${last.version}.`);
  console.log([
    `version=${isNew ? version : ""}`, `code=${codeOf(version)}`, `commit=${git("rev-parse", `${tag}^{commit}`)}`, `notes=${isNew ? notesOf(changed) : ""}`,
  ].join("\n"));
}

/** What the apps and the CLI read. Each finds its own file, an Android app by its processor too. */
export function appsOf({ version, commit }, file) {
  const byProcessor = (name) => Object.fromEntries(["arm64-v8a", "armeabi-v7a"].map((abi) => [abi, file(`${name}-${abi}.apk`)]));
  return { version, code: codeOf(version), commit, android: byProcessor("CourseFlix"), tv: byProcessor("CourseFlix-TV"), windows: file("CourseFlix-Setup.exe"), cli: file("courseflix-cli.tgz") };
}

function list([folder, address]) {
  const { VERSION: version, COMMIT: commit } = process.env;
  const file = (name) => ({ url: `${address}/${name}`, sha256: createHash("sha256").update(readFileSync(path.join(folder, name))).digest("hex") });
  writeFileSync(path.join(folder, "apps.json"), JSON.stringify(appsOf({ version, commit }, file), null, 2));
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [what, ...rest] = process.argv.slice(2);
  ({ plan, list })[what](rest);
}
