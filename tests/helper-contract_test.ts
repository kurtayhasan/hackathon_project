import { Cl } from "@stacks/transactions";
import { describe, expect, it } from "vitest";

/*
  Tests for the helper contract.  These focus on the utility function
  `concat-keys` which concatenates two ASCII strings.  Because the
  helper merely proxies read‑only calls to other contracts, its
  usefulness is largely in off‑chain indexing and cross‑contract
  composition.
*/

const accounts = simnet.getAccounts();
const deployer = accounts.get("wallet_1")!;

describe("helper-contract utilities", () => {
  it("concatenates two strings", () => {
    const res = simnet.callReadOnlyFn(
      "helper-contract",
      "concat-keys",
      [Cl.stringUtf8("a"), Cl.stringUtf8("b")],
      deployer,
    );
    expect(res.result).toBeOk();
    // The returned value should be the concatenation "ab"
    expect(res.result.value.data).toBe("ab");
  });
});