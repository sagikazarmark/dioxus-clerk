import { bindings, defineConfig } from "cf/config";

export default defineConfig({
  worker: {
    name: "dioxus-clerk-demo",
    compatibilityDate: "2026-07-14",
    entrypoint: "dist/worker/index.js",
    workersDev: true,
    previewUrls: true,
    observability: {
      enabled: true,
    },
    domains: ["clerk-demo.dioxus.cc"],
    env: {
      ASSETS: bindings.assets(),
      CLERK_SECRET_KEY: bindings.secret(),
    },
    assets: {
      notFoundHandling: "single-page-application",
      runWorkerFirst: ["/api/*"],
    },
  },
});
