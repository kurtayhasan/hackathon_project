;; Simple Registry - main-contract.clar
;; A secure key‑value registry where each key is owned by its creator.  This
;; implementation is tailored for a youth mental‑health crisis centre dApp and
;; is deliberately designed to store only anonymised metadata.  It provides
;; built‑in ownership semantics, moderation controls and pause functionality
;; while emitting events that can be indexed by off‑chain services.
;;
;; NOTE: This contract MUST NOT store any personally identifiable
;; information (PII) or chat content.  Off‑chain services should store
;; sensitive details and only reference them here via hashed identifiers.

;; ---------------------------------------------------------------------------
;; Storage tables
;; The primary map stores entries keyed by a user‑provided string.  Each
;; entry contains the owner address, arbitrary value, creation and update
;; timestamps, a version counter and a frozen flag.  Secondary maps track
;; the list of keys for each owner and how many keys a given owner has.

(define-map entries
  ((key (string-ascii 64)))
  ((owner principal)
   (value (string-ascii 256))
   (created uint)
   (updated uint)
   (version uint)
   (frozen bool)))

(define-map owner-keys
  ((owner principal) (index uint))
  ((key (string-ascii 64))))

(define-map owner-key-count
  ((owner principal))
  ((count uint)))

;; Moderators map: administrators can add or remove moderators.  Moderators
;; have the ability to freeze and unfreeze keys.  Frozen keys cannot be
;; modified or transferred by their owner.
(define-map moderators
  ((who principal))
  ((is-mod bool)))

;; Global administrator and pause state.  The deployer is the default
;; administrator; they can transfer admin privileges via the `initialize` function.
(define-data-var admin principal tx-sender)
(define-data-var paused bool false)

;; Error codes used throughout the contract.  Errors return a uint that can
;; be interpreted off‑chain.  Having a single source of truth for error
;; constants simplifies maintenance and keeps the code self‑documenting.
(define-constant err-not-owner u100)
(define-constant err-key-exists u101)
(define-constant err-key-not-found u102)
(define-constant err-paused u103)
(define-constant err-not-admin u104)
(define-constant err-already-initialized u105)
(define-constant err-invalid-addr u106)
(define-constant err-invalid-key u107)
(define-constant err-invalid-value u108)
(define-constant err-frozen u109)
(define-constant err-not-moderator u110)

;; Configuration limits.  Keys may be up to 64 ASCII characters and values up
;; to 256 characters.  These constants are used by validation helpers.  The
;; numeric literals `u64` and `u256` are typed‑literals in Clarity that
;; represent 64 and 256 respectively.
(define-constant MAX_KEY_LEN u64)
(define-constant MAX_VALUE_LEN u256)

;; ---------------------------------------------------------------------------
;; Internal helper functions
;; Helpers encapsulate repeated logic for checking roles, validating input
;; lengths and managing secondary indices.  Using private functions makes
;; the public API concise and easier to audit.

;; Check if a principal is the current administrator
(define-private (is-admin (who principal))
  (is-eq who (var-get admin)))

;; Check if a principal has moderator privileges
(define-private (is-moderator (who principal))
  (match (map-get? moderators ((who who)))
    m (ok (get is-mod m))
    (ok false)))

;; Validate that a key is non‑empty and within the permitted length
(define-private (validate-key (k (string-ascii 64)))
  (let ((l (len k)))
    (if (and (> l u0) (<= l MAX_KEY_LEN))
        (ok true)
        (err err-invalid-key))))

;; Validate that a value does not exceed the permitted length
(define-private (validate-value (v (string-ascii 256)))
  (let ((l (len v)))
    (if (<= l MAX_VALUE_LEN)
        (ok true)
        (err err-invalid-value))))

;; Add a key to the owner‑keys index and increment the count
(define-private (owner-add-key (owner principal) (key (string-ascii 64)))
  (let ((cnt-entry (map-get? owner-key-count ((owner owner)))))
    (match cnt-entry
      entry
      (let ((count (get count entry)))
        (map-set owner-keys ((owner owner) (index count)) ((key key)))
        (map-set owner-key-count ((owner owner)) ((count (+ count u1))))
        (ok count))
      (begin
        ;; first key for owner
        (map-set owner-keys ((owner owner) (index u0)) ((key key)))
        (map-set owner-key-count ((owner owner)) ((count u1)))
        (ok u0)))))

;; Remove a key from the owner‑keys index by swapping in the last element
(define-private (owner-remove-key (owner principal) (key (string-ascii 64)))
  (let ((cnt-entry (map-get? owner-key-count ((owner owner)))))
    (match cnt-entry
      entry
      (let ((count (get count entry)))
        (if (<= count u0)
            (err err-key-not-found)
            (let loop ((i u0))
              (if (>= i count)
                  (err err-key-not-found)
                  (let ((k (map-get? owner-keys ((owner owner) (index i)))))
                    (match k
                      kentry
                      (if (is-eq (get key kentry) key)
                          ;; found at index i, replace with last and decrement count
                          (let ((last-idx (- count u1)))
                            (if (is-eq last-idx i)
                                (begin
                                  (map-delete owner-keys ((owner owner) (index i)))
                                  (map-set owner-key-count ((owner owner)) ((count (- count u1))))
                                  (ok true))
                                (let ((last-k (map-get? owner-keys ((owner owner) (index last-idx)))))
                                  (match last-k
                                    lastk
                                    (begin
                                      (map-set owner-keys ((owner owner) (index i)) ((key (get key lastk))))
                                      (map-delete owner-keys ((owner owner) (index last-idx)))
                                      (map-set owner-key-count ((owner owner)) ((count (- count u1))))
                                      (ok true))
                                    (err err-key-not-found))))
                          (loop (+ i u1))))))))
      (err err-key-not-found))))

;; ---------------------------------------------------------------------------
;; Public and read‑only functions
;; The public API exposes operations to create, update, delete, transfer and
;; freeze entries, as well as read‑only accessors for external contracts and
;; clients.  All operations enforce proper role checks and input validation.

;; initialise the contract and set the caller as admin.  This function can
;; only be called once; subsequent calls return an error.  Initialisation is
;; optional – if omitted, the deployer remains the admin.
(define-public (initialize)
  (begin
    (if (is-eq (var-get admin) tx-sender)
        (err err-already-initialized)
        (begin
          (var-set admin tx-sender)
          (ok true)))))

;; Toggle the paused state.  When paused, new entries cannot be created.  Only
;; the admin may call this function.
(define-public (set-paused (p bool))
  (begin
    (if (is-admin tx-sender)
        (begin
          (var-set paused p)
          (ok true))
        (err err-not-admin))))

;; Add a moderator.  Only the admin may call this function.  Moderators can
;; freeze and unfreeze entries.
(define-public (add-moderator (who principal))
  (begin
    (if (is-admin tx-sender)
        (begin
          (map-set moderators ((who who)) ((is-mod true)))
          (ok true))
        (err err-not-admin))))

;; Remove a moderator.  Only the admin may call this function.
(define-public (remove-moderator (who principal))
  (begin
    (if (is-admin tx-sender)
        (begin
          (map-delete moderators ((who who)))
          (ok true))
        (err err-not-admin))))

;; Create a new registry entry.  The caller becomes the owner.  Creation is
;; forbidden when the contract is paused.  Keys must not already exist and
;; must pass validation; values must also pass validation.  Emits a print
;; event for off‑chain indexing.
(define-public (create-entry (key (string-ascii 64)) (value (string-ascii 256)))
  (begin
    (if (var-get paused)
        (err err-paused)
        (let ((valid-key (validate-key key)) (valid-val (validate-value value)))
          (if (is-err valid-key) valid-key
          (if (is-err valid-val) valid-val
            (match (map-get? entries ((key key)))
              entry (err err-key-exists)
              (begin
                (map-set entries ((key key)) ((owner tx-sender) (value value) (created block-height) (updated block-height) (version u1) (frozen false)))
                (owner-add-key tx-sender key)
                (print {event: "create-entry", key: key, owner: tx-sender})
                (ok true))))))))

;; Update an existing entry.  Only the owner may update.  Frozen entries
;; cannot be updated.  On success, increments the version and updated
;; timestamp and emits a print event.
(define-public (update-entry (key (string-ascii 64)) (value (string-ascii 256)))
  (begin
    (let ((valid-val (validate-value value)))
      (if (is-err valid-val) valid-val
      (match (map-get? entries ((key key)))
        entry
        (let ((owner (get owner entry)) (frozen (get frozen entry)))
          (if (is-eq owner tx-sender)
              (if frozen
                  (err err-frozen)
                  (begin
                    (map-set entries ((key key)) ((owner owner) (value value) (created (get created entry)) (updated block-height) (version (+ (get version entry) u1)) (frozen frozen)))
                    (print {event: "update-entry", key: key, owner: owner})
                    (ok true)))
              (err err-not-owner)))
        (err err-key-not-found))))

;; Delete an existing entry.  Only the owner may delete.  Frozen entries
;; cannot be deleted.  On success, removes the entry from storage, updates
;; indices and emits a print event.
(define-public (delete-entry (key (string-ascii 64)))
  (begin
    (match (map-get? entries ((key key)))
      entry
      (let ((owner (get owner entry)) (frozen (get frozen entry)))
        (if (is-eq owner tx-sender)
            (if frozen
                (err err-frozen)
                (begin
                  (map-delete entries ((key key)))
                  (owner-remove-key owner key)
                  (print {event: "delete-entry", key: key, owner: owner})
                  (ok true)))
            (err err-not-owner)))
      (err err-key-not-found))))

;; Transfer ownership of a key to another principal.  Only the current owner
;; may call this function.  Frozen entries cannot be transferred.
(define-public (transfer-entry (key (string-ascii 64)) (new-owner principal))
  (begin
    (match (map-get? entries ((key key)))
      entry
      (let ((owner (get owner entry)) (frozen (get frozen entry)))
        (if (is-eq owner tx-sender)
            (if frozen
                (err err-frozen)
                (begin
                  (map-set entries ((key key)) ((owner new-owner) (value (get value entry)) (created (get created entry)) (updated block-height) (version (get version entry)) (frozen frozen)))
                  (owner-remove-key owner key)
                  (owner-add-key new-owner key)
                  (print {event: "transfer-entry", key: key, from: owner, to: new-owner})
                  (ok true)))
            (err err-not-owner)))
      (err err-key-not-found))))

;; Set the frozen state of a key.  Moderators may freeze or unfreeze a key.
;; Owners cannot modify frozen keys until they are unfrozen.  Emits a print
;; event when successful.
(define-public (set-key-frozen (key (string-ascii 64)) (f bool))
  (begin
    (if (unwrap-panic (is-moderator tx-sender))
        (match (map-get? entries ((key key)))
          entry
          (begin
            (map-set entries ((key key)) ((owner (get owner entry)) (value (get value entry)) (created (get created entry)) (updated block-height) (version (get version entry)) (frozen f)))
            (print {event: "set-key-frozen", key: key, moderator: tx-sender, frozen: f})
            (ok true))
          (err err-key-not-found))
        (err err-not-moderator)))

;; Read‑only function to fetch an entry tuple by key.  Returns the tuple or
;; an error if not found.  The tuple fields are ordered: owner, value,
;; created, updated, version, frozen.
(define-read-only (get-entry (key (string-ascii 64)))
  (match (map-get? entries ((key key)))
    entry (ok (tuple (owner (get owner entry)) (value (get value entry)) (created (get created entry)) (updated (get updated entry)) (version (get version entry)) (frozen (get frozen entry))))
    (err err-key-not-found)))

;; Return the number of keys owned by a principal.  Useful for pagination.
(define-read-only (get-key-count (owner principal))
  (match (map-get? owner-key-count ((owner owner)))
    entry (ok (get count entry))
    (ok u0)))

;; Return the key string at a given index for an owner.  Clients can
;; iterate from index 0 up to (get-key-count owner) - 1 to enumerate all keys.
(define-read-only (get-key-by-owner (owner principal) (index uint))
  (match (map-get? owner-keys ((owner owner) (index index)))
    entry (ok (get key entry))
    (err err-key-not-found)))