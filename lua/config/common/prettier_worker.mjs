// Keeps prettier (and its plugins) loaded between formats, starting it takes up to a second.
// Usage: node prettier_worker.mjs PRETTIER_DIR NEED_CONFIG, with the project root as the cwd
// Reads {id, file, text} and writes {id, output|skip|error|restart}, one JSON object per line.
import fs from "node:fs";
import path from "node:path";
import readline from "node:readline";
import { createRequire } from "node:module";
import { pathToFileURL } from "node:url";

const [dir, needConfig] = process.argv.slice(2);

// stdout is for responses only, plugins may try to log to it
const respond = msg => process.stdout.write(JSON.stringify(msg) + "\n");
console.log = console.info = console.debug = console.error;

const esm = path.join(dir, "index.mjs");
const loading = fs.existsSync(esm)
    ? import(pathToFileURL(esm)).then(mod => mod.default ?? mod)
    : Promise.resolve().then(() => createRequire(path.join(dir, "package.json"))(dir));
loading.catch(() => {}); // reported by the request
const isV2 = JSON.parse(fs.readFileSync(path.join(dir, "package.json"), "utf8")).version.startsWith("2.");

/** Modules can't be reloaded, so a changed JS config needs a new process */
const jsConfigs = new Map();
function jsConfigChanged(config) {
    if (!config || !/\.[cm]?[jt]s$/.test(config)) return false;
    const mtime = fs.statSync(config).mtimeMs;
    if (!jsConfigs.has(config)) jsConfigs.set(config, mtime);
    return jsConfigs.get(config) !== mtime;
}

async function handle({ file, text }) {
    const prettier = await loading;
    await prettier.clearConfigCache();
    const configFile = await prettier.resolveConfigFile(file);
    if (needConfig === "true" && !configFile) return { skip: "unconfigured" };
    if (jsConfigChanged(configFile)) return { restart: true };

    const config = await prettier.resolveConfig(file, { editorconfig: true, useCache: false });
    const info = await prettier.getFileInfo(file, {
        ignorePath: isV2 ? ".prettierignore" : [".gitignore", ".prettierignore"],
        plugins: config?.plugins ?? [],
        resolveConfig: false,
    });
    if (info.ignored) return { skip: "ignored" };
    if (!info.inferredParser && !config?.parser) return { skip: "parser" };
    return { output: await prettier.format(text, { ...config, filepath: file }) };
}

for await (const line of readline.createInterface({ input: process.stdin })) {
    const req = JSON.parse(line);
    const res = await handle(req).catch(err => ({ error: String(err?.message ?? err) }));
    respond({ id: req.id, ...res });
}
