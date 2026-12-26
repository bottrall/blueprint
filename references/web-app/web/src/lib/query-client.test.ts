import { describe, expect, it } from "vitest";

import { createQueryClient } from "./query-client.ts";

describe(createQueryClient, () => {
  it("marks every query stale after a change", async () => {
    const queryClient = createQueryClient();
    queryClient.setQueryData(["balance"], 1);

    await queryClient
      .getMutationCache()
      .build(queryClient, { mutationFn: () => Promise.resolve() })
      .execute(null);

    expect(queryClient.getQueryState(["balance"])?.isInvalidated).toBe(true);
  });
});
