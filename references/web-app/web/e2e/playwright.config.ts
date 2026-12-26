import { fileURLToPath } from "node:url";

import { defineConfig, devices } from "@playwright/test";

const origin = "http://localhost:4173";
const apiOrigin = "http://localhost:9293";

export default defineConfig({
  testDir: ".",
  outputDir: fileURLToPath(new URL("test-results", import.meta.url)),
  fullyParallel: true,
  forbidOnly: Boolean(process.env.CI),
  retries: process.env.CI ? 1 : 0,
  reporter: process.env.CI ? "github" : "list",
  use: {
    baseURL: origin,
    trace: "on-first-retry",
  },
  projects: [{ name: "chromium", use: { ...devices["Desktop Chrome"] } }],
  webServer: [
    {
      command: [
        "mkdir -p tmp",
        "rm -f tmp/e2e.sqlite3*",
        "bundle exec skyward migrate",
        `exec bundle exec falcon serve --bind ${apiOrigin} --count 1`,
      ].join(" && "),
      cwd: "../../api",
      env: { DATABASE_URL: "sqlite://tmp/e2e.sqlite3" },
      url: `${apiOrigin}/api/up`,
      reuseExistingServer: false,
    },
    {
      command: "pnpm exec vite build && pnpm exec vite preview",
      cwd: "..",
      url: origin,
      reuseExistingServer: !process.env.CI,
    },
  ],
});
