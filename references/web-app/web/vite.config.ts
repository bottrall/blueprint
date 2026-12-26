import { fileURLToPath } from "node:url";

import babel from "@rolldown/plugin-babel";
import { sentryVitePlugin } from "@sentry/vite-plugin";
import tailwindcss from "@tailwindcss/vite";
import react, { reactCompilerPreset } from "@vitejs/plugin-react";
import { defineConfig } from "vite";

export default defineConfig({
  resolve: {
    alias: { "~": fileURLToPath(new URL("src", import.meta.url)) },
  },
  server: {
    port: 5173,
    strictPort: true,
    proxy: { "/api": "http://localhost:9292" },
  },
  preview: {
    port: 4173,
    strictPort: true,
    proxy: { "/api": "http://localhost:9293" },
  },
  plugins: [
    react(),
    !process.env.VITEST && babel({ presets: [reactCompilerPreset()] }),
    tailwindcss(),
    sentryVitePlugin({ org: "{{sentry_org}}", project: "{{name}}-web", telemetry: false }),
  ],
});
