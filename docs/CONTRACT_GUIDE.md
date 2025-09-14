# Contract Guide

This document explains the purpose and behaviour of each Clarity smart contract in this project.  The system consists of three contracts:

* **main-contract.clar** – Implements a secure key‑value registry tailored for storing anonymised metadata associated with a youth mental‑health crisis centre.  Each key is owned by its creator and can be updated, deleted or transferred only by that owner.  Administrators and moderators can enforce safety controls such as pausing writes and freezing individual keys.
* **helper-contract.clar** – Declares a `registrable-trait` describing the public interface of the registry and exposes proxy functions for querying registry data from other contracts.  It also contains a utility function `concat-keys` for building composite keys off‑chain.
* **hello-world.clar** – A simple demonstrative contract used to showcase basic Clarity patterns and provide starter examples for new developers.  It returns static values and conditional errors.

## main-contract.clar

The registry contract uses three maps to manage state:

| Map | Key | Value | Purpose |
| --- | --- | --- | --- |
| `entries` | `(key (string-ascii 64))` | `(owner principal, value (string-ascii 256), created uint, updated uint, version uint, frozen bool)` | Stores metadata entries keyed by a user‑provided string. |
| `owner-keys` | `(owner principal, index uint)` | `(key (string-ascii 64))` | Allows enumeration of keys owned by a principal. |
| `owner-key-count` | `(owner principal)` | `(count uint)` | Tracks how many keys each owner has. |

### Public functions

| Function | Signature | Description |
| --- | --- | --- |
| `initialize` | `() -> (response bool uint)` | Optionally sets the caller as the new admin. Can only be called once. |
| `set-paused` | `(bool) -> (response bool uint)` | Toggles the global pause flag. When `true`, new entries cannot be created. Admin only. |
| `add-moderator` / `remove-moderator` | `(principal) -> (response bool uint)` | Grants or revokes moderator privileges. Admin only. |
| `create-entry` | `(key (string-ascii 64), value (string-ascii 256)) -> (response bool uint)` | Creates a new entry. Validates the key and value, ensures the contract is not paused and the key does not already exist. Emits a `create-entry` print. |
| `update-entry` | `(key (string-ascii 64), value (string-ascii 256)) -> (response bool uint)` | Updates the value of an existing entry and bumps its version. Only the owner may call. Fails if the key is frozen. Emits an `update-entry` print. |
| `delete-entry` | `(key (string-ascii 64)) -> (response bool uint)` | Removes an entry. Only the owner may call. Fails if the key is frozen. Emits a `delete-entry` print. |
| `transfer-entry` | `(key (string-ascii 64), new-owner principal) -> (response bool uint)` | Transfers ownership of an entry to another principal. Only the owner may call. Fails if the key is frozen. Emits a `transfer-entry` print. |
| `set-key-frozen` | `(key (string-ascii 64), frozen bool) -> (response bool uint)` | Moderators may freeze or unfreeze an entry. When frozen, the owner cannot update, delete or transfer the entry. Emits a `set-key-frozen` print. |

### Read‑only functions

| Function | Signature | Description |
| --- | --- | --- |
| `get-entry` | `(key (string-ascii 64)) -> (response (tuple (owner principal) (value (string-ascii 256)) (created uint) (updated uint) (version uint) (frozen bool)) uint)` | Returns the entry tuple or an error code if the key does not exist. |
| `get-key-count` | `(owner principal) -> (response uint uint)` | Returns how many keys a principal owns. |
| `get-key-by-owner` | `(owner principal, index uint) -> (response (string-ascii 64) uint)` | Returns the key string at a given index for an owner. Used for pagination. |

### Error codes

The contract uses numeric error codes to signal failures.  Off‑chain clients should map these codes to user‑friendly messages.  Refer to the source for the full list of constants (e.g. `err-not-owner = 100`, `err-key-exists = 101`, etc.).

## helper-contract.clar

The helper contract declares the `registrable-trait` interface expected of registry contracts.  Other contracts can import this trait to ensure type safety when calling into the registry.  It also provides three proxy functions – `query-entry`, `query-count` and `query-key-by-owner` – that simply forward read‑only calls to a given registry contract.

The utility function `concat-keys` concatenates two strings and returns the result.  This can be useful when constructing composite keys off‑chain.  Callers should ensure that the resulting string does not exceed the maximum key length enforced by the registry.

## hello-world.clar

This contract is intentionally simple.  It exposes one read‑only function (`say-hi`) that returns a greeting, another read‑only function (`echo-number`) that returns its argument, and a public function (`check-it`) that returns `ok 1` when the input flag is `true` and an error code `u100` when the flag is `false`.  It serves as a reference for newcomers to Clarity.