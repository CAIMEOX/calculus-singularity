import path from "node:path";
import { spawn } from "node:child_process";
import { defineConfig, normalizePath } from "vite";

const rootDir = process.cwd();
const mainPackage = "cmd/main";
const moonbitEntry = normalizePath(
  path.resolve(rootDir, "_build/js/debug/build", mainPackage, "main.js"),
);

function buildMoonbit() {
  return new Promise((resolve, reject) => {
    const proc = spawn("moon", ["build", mainPackage, "--target", "js"], {
      cwd: rootDir,
      stdio: "inherit",
    });
    proc.on("error", reject);
    proc.on("close", (code, signal) => {
      if (code === 0) {
        resolve();
      } else {
        reject(new Error(`moon build failed (${code ?? signal})`));
      }
    });
  });
}

function moonbitWatchPlugin() {
  let pending = false;
  let buildPromise;

  async function buildPendingChanges() {
    while (pending) {
      pending = false;
      try {
        await buildMoonbit();
      } catch (error) {
        if (!pending) throw error;
      }
    }
  }

  function runBuild() {
    pending = true;
    buildPromise ??= buildPendingChanges().finally(() => {
      buildPromise = undefined;
    });
    return buildPromise;
  }

  return {
    name: "moonbit-watch",
    buildStart: runBuild,
    configureServer(server) {
      const client = server.environments.client;
      const trigger = (changedPath) => {
        const relativePath = path.relative(rootDir, changedPath);
        const [directory] = relativePath.split(path.sep);
        const isMoonbitSource =
          ["cmd", "model", "web"].includes(directory) &&
          (relativePath.endsWith(".mbt") ||
            path.basename(relativePath) === "moon.pkg");
        if (relativePath !== "moon.mod" && !isMoonbitSource) return;

        const alreadyBuilding = buildPromise !== undefined;
        const build = runBuild();
        if (alreadyBuilding) return;

        build
          .then(() => {
            client.moduleGraph.onFileChange(moonbitEntry);
            client.hot.send({ type: "full-reload" });
          })
          .catch((error) =>
            server.config.logger.error(`[moonbit-watch] ${error.message}`),
          );
      };
      server.watcher.on("add", trigger);
      server.watcher.on("change", trigger);
      server.watcher.on("unlink", trigger);
    },
  };
}

export default defineConfig({
  server: {
    port: 3000,
    host: "0.0.0.0",
    // The plugin reloads the compiled entry after the build succeeds.
    watch: { ignored: ["**/.mooncakes/**", "**/_build/**"] },
  },
  plugins: [moonbitWatchPlugin()],
});
