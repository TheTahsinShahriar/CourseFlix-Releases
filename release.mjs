import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import path from "node:path";
import { pathToFileURL } from "node:url";

const OF_WINDOWS = ["installer", "key", "main", "process", "system", "tray", "web"].map((name) => `:(exclude)windows/src/${name}.rs`);

const FOLDERS = {
  "Android": ["android", ":(exclude)android/app/src/tv"],
  "Android TV": ["android"],
  "Windows": ["windows"],
  "Mac": ["desktop", "windows/src", ":(exclude)desktop/linux", ...["installer", "keyring", "process", "screen", "system", "tray"].map((name) => `:(exclude)desktop/src/${name}.rs`), ...OF_WINDOWS],
  "Linux": ["desktop", "windows/src", ":(exclude)desktop/mac", ":(exclude)desktop/src/mac", ...OF_WINDOWS],
  "the terminal": ["cli"],
};

export function codeOf(version) {
  const [major, minor, patch] = version.split(".").map(Number);
  return major * 10000 + minor * 100 + patch;
}

export function notesOf(apps) {
  return `This version updates CourseFlix for ${new Intl.ListFormat("en-GB").format(apps)}. Installed apps update themselves.`;
}

function plan([main, lastFile]) {
  const git = (...args) => execFileSync("git", ["-C", main, ...args], { encoding: "utf8" }).trim();
  const last = existsSync(lastFile) ? JSON.parse(readFileSync(lastFile, "utf8")) : null;
  const [tag] = git("tag", "--list", "v*", "--sort=-version:refname").split("\n");
  if (!tag) throw new Error("There is no version yet.");
  const version = tag.slice(1);
  const apps = Object.keys(FOLDERS).filter((app) => app !== "Linux" || process.env.PUBLISH_LINUX === "true");
  const changed = apps.filter((app) => !last || (app === "Linux" && !last.linux) || (app === "Mac" && !last.mac) || git("log", "--format=%H", `v${last.version}..${tag}`, "--", ...FOLDERS[app]) !== "");
  const isNew = changed.length > 0 && (!last || codeOf(version) > last.code);
  if (!isNew) console.error(`The apps did not change since ${last.version}.`);
  console.log([
    `version=${isNew ? version : ""}`, `newest=${version}`, `code=${codeOf(version)}`, `commit=${git("rev-parse", `${tag}^{commit}`)}`, `notes=${isNew ? notesOf(changed) : ""}`,
  ].join("\n"));
}

function linuxFiles(file, has) {
  const names = { x86_64: { appimage: "CourseFlix-x86_64.AppImage", deb: "CourseFlix-amd64.deb" }, aarch64: { appimage: "CourseFlix-aarch64.AppImage", deb: "CourseFlix-arm64.deb" } };
  const found = Object.entries(names).filter(([, files]) => Object.values(files).every(has));
  return found.length ? { linux: Object.fromEntries(found.map(([processor, { appimage, deb }]) => [processor, { appimage: file(appimage), deb: file(deb) }])) } : {};
}

export function appsOf({ version, commit }, file, has) {
  const byProcessor = (name) => Object.fromEntries(["arm64-v8a", "armeabi-v7a", "universal"].map((abi) => [abi, file(`${name}-${abi}.apk`)]));
  return { version, code: codeOf(version), commit, android: byProcessor("CourseFlix"), tv: byProcessor("CourseFlix-TV"), windows: file("CourseFlix-Setup.exe"), ...linuxFiles(file, has), ...(has("CourseFlix-Mac.zip") ? { mac: file("CourseFlix-Mac.zip") } : {}), cli: file("courseflix-cli.tgz") };
}

function list([folder, address]) {
  const { VERSION: version, COMMIT: commit } = process.env;
  const file = (name) => ({ url: `${address}/${name}`, sha256: createHash("sha256").update(readFileSync(path.join(folder, name))).digest("hex") });
  writeFileSync(path.join(folder, "apps.json"), JSON.stringify(appsOf({ version, commit }, file, (name) => existsSync(path.join(folder, name))), null, 2));
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [what, ...rest] = process.argv.slice(2);
  ({ plan, list })[what](rest);
}
