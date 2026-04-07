import path from "node:path";
import { spawn } from "node:child_process";
import { defineConfig } from "vite";

const rootDir = process.cwd();

function moonbitWatchPlugin() {
  const watchGlobs = [
    path.resolve(rootDir, "model/**/*.mbt"),
    path.resolve(rootDir, "web/**/*.mbt"),
    path.resolve(rootDir, "cmd/**/*.mbt"),
    path.resolve(rootDir, "moon.mod.json"),
    path.resolve(rootDir, "**/moon.pkg"),
    path.resolve(rootDir, "**/moon.pkg.json"),
  ];
  let building = false;
  let pending = false;
  let buildPromise = null;

  const runBuild = () => {
    if (building) {
      pending = true;
      return buildPromise ?? Promise.resolve();
    }
    building = true;
    buildPromise = new Promise((resolveBuild, rejectBuild) => {
      const proc = spawn("moon", ["build", "cmd/main", "--target", "js"], {
        cwd: rootDir,
        stdio: "inherit",
      });
      proc.on("error", (err) => {
        building = false;
        buildPromise = null;
        rejectBuild(err);
      });
      proc.on("close", (code) => {
        building = false;
        if (code !== 0) {
          buildPromise = null;
          rejectBuild(
            new Error(`moon build failed with exit code ${code ?? "unknown"}`),
          );
          return;
        }
        buildPromise = null;
        resolveBuild();
        if (pending) {
          pending = false;
          runBuild().catch((err) =>
            console.error("[moonbit-watch] rebuild failed", err),
          );
        }
      });
    });
    return buildPromise;
  };

  return {
    name: "moonbit-watch",
    async configureServer(server) {
      await runBuild().catch((err) =>
        console.error("[moonbit-watch] initial build failed", err),
      );
      server.watcher.add(watchGlobs);
      const trigger = (changedPath) => {
        const relativePath = path.relative(rootDir, changedPath);
        if (relativePath.startsWith("..") || path.isAbsolute(relativePath)) {
          return;
        }
        if (
          !relativePath.endsWith(".mbt") &&
          relativePath !== "moon.mod.json" &&
          !relativePath.endsWith("moon.pkg") &&
          !relativePath.endsWith("moon.pkg.json")
        ) {
          return;
        }
        runBuild()
          .then(() => {
            server.ws.send({ type: "full-reload" });
          })
          .catch((err) =>
            console.error("[moonbit-watch] rebuild failed", err),
          );
      };
      server.watcher.on("add", trigger);
      server.watcher.on("change", trigger);
      server.watcher.on("unlink", trigger);
    },
    async buildStart() {
      await runBuild();
    },
  };
}

export default defineConfig({
  server: {
    port: 3000,
    host: "0.0.0.0",
  },
  plugins: [moonbitWatchPlugin()],
});
