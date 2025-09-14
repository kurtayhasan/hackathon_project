# Security Considerations

This document highlights the key security considerations for the VibeOnStacks registry contracts and provides guidance for reviewers and auditors.  While Clarity eliminates many classes of vulnerabilities common in other smart‑contract platforms (e.g. reentrancy), it is still important to understand and mitigate potential risks.

## Minimal state and PII

The **primary security design goal** of this project is to avoid storing personally identifiable information (PII) on‑chain.  Instead, the contract stores only anonymised metadata such as hashed identifiers, telephone numbers or resource descriptors.  Sensitive data (session transcripts, names, addresses, chat histories) must be kept off‑chain in a secure database.  Off‑chain services should reference records in the registry using the key as a handle.

## Role management

The contract implements three distinct roles:

| Role         | Capabilities                                                  |
|-------------|---------------------------------------------------------------|
| **Admin**   | Toggle pause state, add/remove moderators, transfer admin.    |
| **Moderator**| Freeze/unfreeze keys owned by any user.                     |
| **Owner**   | Update, delete or transfer their own keys.                   |


### Best practices

- **Initial admin assignment:** The deployer is the initial admin.  To minimise centralisation, transfer admin rights to a dedicated DAO or multi‑sig after deployment by calling `initialize` from the new admin account.
- **Moderator selection:** Only add trusted accounts as moderators.  Moderators can freeze entries and therefore temporarily block updates.  They cannot modify values directly.
- **Least privilege:** Do not grant more privileges than necessary.  For example, regular users should never be able to pause the contract or freeze other users’ keys.

## Input validation

All external functions validate their inputs:

- Keys must be non‑empty ASCII strings no longer than 64 characters.
- Values must be ASCII strings no longer than 256 characters.
- When transferring ownership, the target principal must be a valid Stacks address.

Failing validation returns an error code (e.g. `err-invalid-key` or `err-invalid-value`) without modifying state.

## Error handling

The contract uses numeric error codes instead of generic `err` messages.  This approach makes it easier for front‑end developers and indexers to understand the reason for failure.  The codes are defined once at the top of `main-contract.clar` and referenced throughout the code.

## Pause and freeze mechanism

- **Pause state:** When `paused = true`, new entries cannot be created.  Existing entries can still be read and updated by their owners.  Use this switch to respond quickly to incidents (e.g. a discovered exploit in off‑chain infrastructure).
- **Frozen keys:** Moderators can freeze individual keys, preventing updates, deletes and transfers until the key is unfrozen.  Freezing does **not** restrict reads.

## Gas and length limits

Clarity imposes limits on the size of strings and the complexity of a single transaction.  The contract uses explicit constants (`MAX_KEY_LEN`, `MAX_VALUE_LEN`) to enforce these limits early.  Additionally, helper functions break up tasks like key removal into simple loops so they remain within the 10,000 step execution limit.

## Testing and auditing

- **Unit tests:** The `tests/` directory contains comprehensive unit tests that cover typical interactions and edge cases, including permission checks, versioning and pagination.
- **Integration tests:** The integration test simulates user flows across contracts to ensure they work together correctly.
- **Formal analysis:** Consider using [Clarity’s static analysis tools](https://docs.hiro.so/clarity/clarinet/validation-and-analysis) (`clarinet check`, `clarinet analyse`) to detect potential infinite loops or unsafe patterns.
- **Independent audit:** Before deploying to mainnet, seek an independent security audit.  Reviewers should pay special attention to role management, state invariants and potential abuse of the freeze mechanism.

## Upgradeability and immutability

Clarity contracts are immutable once deployed; they cannot be upgraded or patched.  To introduce new features, you must deploy a new version of the contract and migrate state manually.  Plan accordingly, and keep administrative privileges safe to avoid getting locked out of the contract.