import { Cl } from "@stacks/transactions";
import { describe, expect, it } from "vitest";

/*
  A simple integration scenario combining create and transfer operations.
  It demonstrates how different public functions interact and verifies that
  ownership transfers persist correctly.  Expand this file to cover more
  high‑level workflows in your application.
*/

const accounts = simnet.getAccounts();
const deployer = accounts.get("wallet_1")!;
const user2 = accounts.get("wallet_2")!;

describe("Integration tests", () => {
  it("create, transfer, and verify ownership", () => {
    simnet.callPublicFn(
      "main-contract",
      "create-entry",
      [Cl.stringUtf8("ikey"), Cl.stringUtf8("ival")],
      deployer,
    );

    simnet.callPublicFn(
      "main-contract",
      "transfer-entry",
      [Cl.stringUtf8("ikey"), Cl.principal(user2.address)],
      deployer,
    );

    const read = simnet.callReadOnlyFn(
      "main-contract",
      "get-entry",
      [Cl.stringUtf8("ikey")],
      user2,
    );

    expect(read.result).toBeOk();
    const entry = read.result.value;
    // owner field is at index 0
    expect(entry[0].value).toBe(user2.address);
  });
});