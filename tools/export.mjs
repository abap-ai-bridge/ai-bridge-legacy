// Writes one zip per repository into dist/ for offline repositories of abapGit on an old release.
// The shared repositories are made for ABAP Cloud too. This removes what an old release does not know:
// the ABAP language version, the unit tests (they use newer test classes) and translation settings.
import { spawnSync } from "node:child_process";
import { mkdirSync, mkdtempSync, readdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, relative, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { zipSync } from "fflate";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const dist = join(root, "dist");
// Another version: AIB_BASE=<folder of ai-bridge-base> for a local copy, the same with the others
const sources = [
  { name: "ai-bridge-base", folder: process.env.AIB_BASE },
  { name: "ai-bridge-mcp", folder: process.env.AIB_MCP },
  { name: "ai-bridge-agent", folder: process.env.AIB_AGENT },
  { name: "ai-bridge-onprem", folder: process.env.AIB_ONPREM },
  { name: "ai-bridge-legacy", folder: root },
];
// Needs IF_OO_ADT_CLASSRUN. Report ZAIB_MAINTAIN_AGENT does the same.
const LEFT_OUT = /zcl_aib_agent_setup\.clas\.|\.testclasses\.abap$|\.po$/;

const convert = (text) => text
  .replace(/\r\n/g, "\n")
  .replace(/<UNICODE>5<\/UNICODE>/g, "<UNICODE>X</UNICODE>")
  .replace(/^ *<ABAP_LANGUAGE_VERSION>.*<\/ABAP_LANGUAGE_VERSION>\n/gm, "")
  .replace(/^ *<WITH_UNIT_TESTS>.*<\/WITH_UNIT_TESTS>\n/gm, "");

const convertSettings = (text) => text
  .replace(/^ *<(I18N_LANGUAGES|WITHOUT_TRANSLATION)>[\s\S]*?<\/\1>\n/gm, "")
  .replace(/^ *<USE_LXE>.*<\/USE_LXE>\n/gm, "");

const filesBelow = (folder) => readdirSync(folder, { withFileTypes: true, recursive: true })
  .filter((entry) => entry.isFile())
  .map((entry) => join(entry.parentPath, entry.name))
  .sort();

const clones = mkdtempSync(join(tmpdir(), "aib-export-"));
try {
  rmSync(dist, { recursive: true, force: true });
  for (const { name, folder } of sources) {
    let source = folder && resolve(folder);
    if (!source) {
      source = join(clones, name);
      const { status } = spawnSync("git", ["clone", "--quiet", "--depth", "1",
        `https://github.com/abap-ai-bridge/${name}`, source], { stdio: "inherit" });
      if (status !== 0) throw new Error(`Cannot clone ${name}`);
    }
    const content = {
      ".abapgit.xml": convertSettings(convert(readFileSync(join(source, ".abapgit.xml"), "utf8"))),
    };
    for (const file of filesBelow(join(source, "src"))) {
      if (!LEFT_OUT.test(file)) {
        content[relative(source, file).replaceAll("\\", "/")] = convert(readFileSync(file, "utf8"));
      }
    }
    const zip = {};
    for (const [path, text] of Object.entries(content)) {
      const target = join(dist, name, path);
      mkdirSync(dirname(target), { recursive: true });
      writeFileSync(target, text);
      zip[path] = new TextEncoder().encode(text);
    }
    writeFileSync(join(dist, `${name}.zip`), zipSync(zip));
    console.log(`dist/${name}.zip: ${Object.keys(zip).length} files`);
  }
} finally {
  rmSync(clones, { recursive: true, force: true });
}
