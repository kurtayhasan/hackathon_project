;; Helper contract for the registry.  This contract defines a trait
;; describing the interface exposed by `main-contract.clar` and provides
;; convenience functions for other contracts or off‑chain indexers.  Using
;; this helper avoids having to duplicate `contract-call?` patterns in
;; multiple places.

;; Trait describing the registry interface expected by helper functions.
(define-trait registrable-trait
  (
    ;; Fetch an entry by key.  Returns a tuple or an error code.
    (get-entry (string-ascii 64) (response (tuple (owner principal) (value (string-ascii 256)) (created uint) (updated uint) (version uint) (frozen bool)) uint))
    ;; Get the number of keys owned by a principal.
    (get-key-count (principal) (response uint uint))
    ;; Get the key string at a given index for an owner.
    (get-key-by-owner (principal uint) (response (string-ascii 64) uint))
  ))

;; Proxy read‑only call to another contract implementing the registry trait.
;; These functions return the raw result of the contract call.  Callers
;; should handle the `response` type accordingly.

;; Query an entry from a registry contract
(define-read-only (query-entry (contract-principal principal) (key (string-ascii 64)))
  (contract-call? contract-principal get-entry key))

;; Query the key count for a given owner
(define-read-only (query-count (contract-principal principal) (owner principal))
  (contract-call? contract-principal get-key-count owner))

;; Query a key by index for a given owner
(define-read-only (query-key-by-owner (contract-principal principal) (owner principal) (index uint))
  (contract-call? contract-principal get-key-by-owner owner index))

;; Concatenate two keys into a single string.  This utility can be used by
;; callers to construct composite keys off‑chain in a deterministic way.  It
;; simply concatenates the two input strings.  Callers should ensure that
;; the resulting length does not exceed the maximum key length in the
;; registry contract (64 characters).
(define-read-only (concat-keys (a (string-ascii 64)) (b (string-ascii 64)))
  (ok (concat a b)))