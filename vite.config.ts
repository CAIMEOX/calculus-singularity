import path from "node:path";
import { spawn } from "node:child_process";
import { defineConfig } from "vite";

function moonbitWatchPlugin() {
  const logicDir = path.resolve(__dirname, "logic");
  const watchGlobs = [
    path.resolve(logicDir, "src/**/*.mbt"),
    path.resolve(logicDir, "cmd/**/*.mbt"),
    path.resolve(logicDir, "moon.mod.json"),
    path.resolve(logicDir, "**/moon.pkg"),
    path.resolve(logicDir, "**/moon.pkg.json"),
  ];
  let building = false;
  let pending = false;
  let buildPromise: Promise<void> | null = null;

  const runBuild = () => {
    if (building) {
      pending = true;
      return buildPromise ?? Promise.resolve();
    }
    building = true;
    buildPromise = new Promise((resolveBuild, rejectBuild) => {
      const proc = spawn("moon", ["build", "cmd/main", "--target", "js"], {
        cwd: logicDir,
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
            new Error(`moon build failed with exit code ${code ?? "unknown"}`)
          );
          return;
        }
        buildPromise = null;
        resolveBuild(void 0);
        if (pending) {
          pending = false;
          runBuild().catch((err) =>
            console.error("[moonbit-watch] rebuild failed", err)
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
        console.error("[moonbit-watch] initial build failed", err)
      );
      server.watcher.add(watchGlobs);
      const trigger = (changedPath: string) => {
        const relativePath = path.relative(logicDir, changedPath);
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
            console.error("[moonbit-watch] rebuild failed", err)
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
  resolve: {
    alias: {
      "@": path.resolve(__dirname, "."),
    },
  },
});
