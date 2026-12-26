import { setImmediate } from "node:timers/promises";

import "@testing-library/jest-dom/vitest";
import { cleanup } from "@testing-library/react";
import { afterAll, afterEach, beforeAll, expect } from "vitest";

import { apiServer } from "./api-server.ts";

const unhandledRequests: string[] = [];

beforeAll(() => {
  apiServer.events.on("request:unhandled", ({ request }) => {
    unhandledRequests.push(`${request.method} ${request.url}`);
  });
  apiServer.listen({ onUnhandledFrame: "error" });
});

afterEach(async () => {
  await setImmediate();
  cleanup();
  apiServer.resetHandlers();
  expect(unhandledRequests.splice(0)).toStrictEqual([]);
});

afterAll(() => {
  apiServer.close();
});
