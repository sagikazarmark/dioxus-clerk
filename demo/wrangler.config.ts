import { defineWranglerConfig } from "wrangler/experimental-config";

export default defineWranglerConfig({
  noBundle: true,
  build: {
    command: "just bundle",
  },
  assetsDirectory: "dist/public",
});
