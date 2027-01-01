// Runs the ABAP Unit tests on Node.js. Needs no SAP system.
// Not covered here: the reports, recording in requests, real HTTP and real authorizations.
import { spawnSync } from "node:child_process";
import { cpSync, mkdirSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join, relative, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "../..");
const build = join(root, "build");
const OPEN_ABAP_CORE = "84cd297ed4403619e848e9b2552beed47215ae72";

// Another version: AIB_BASE=<folder of ai-bridge-base> for a local copy, the same with AIB_MCP and AIB_AGENT
const library = (name, variable, packages) => {
  const folder = process.env[variable];
  return {
    ...(folder ? { folder: relative(build, resolve(folder)) }
      : { url: `https://github.com/abap-ai-bridge/${name}`, ref: "main" }),
    files: `/src/${packages}/**/*.*`,
    // Authorization objects cannot be transpiled
    exclude_filter: ["\\.(suso|auth)\\.xml$", "testclasses"],
  };
};

rmSync(build, { recursive: true, force: true });
mkdirSync(build);
cpSync(join(root, "src"), join(build, "src"), {
  recursive: true,
  // Reports have screens, and the recorder calls the transport system
  filter: (path) => !/\.(prog|sicf)\.|zcl_aib_recorder\./.test(path),
});
cpSync(join(root, "test/offstack/setup.mjs"), join(build, "setup.mjs"));
writeFileSync(join(build, "abap_transpile.json"), JSON.stringify({
  input_folder: "src",
  output_folder: "output",
  libs: [
    { url: "https://github.com/open-abap/open-abap-core", ref: OPEN_ABAP_CORE },
    library("ai-bridge-base", "AIB_BASE", "{zaib_base_json,zaib_base_core,zaib_base_cloud}"),
    library("ai-bridge-mcp", "AIB_MCP", "{zaib_mcp_protocol,zaib_mcp_adapter}"),
    library("ai-bridge-agent", "AIB_AGENT", "zaib_agent_core"),
  ],
  write_unit_tests: true,
  options: {
    addFilenames: true,
    addCommonJS: true,
    unknownTypes: "runtimeError",
    setup: { filename: "../setup.mjs", preFunction: "setup" },
  },
}, null, 2));

const run = (args) => {
  const { status, error } = spawnSync(process.execPath, args, { cwd: build, stdio: "inherit" });
  if (error) throw error;
  if (status !== 0) process.exit(status ?? 1);
};
run([join(root, "node_modules/@abaplint/transpiler-cli/abap_transpile")]);
run(["output/index.mjs"]);
