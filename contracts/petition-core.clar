;; PetitionX - On-Chain Citizen Petitions Platform
;; A decentralized petition system built on Stacks blockchain
;; Enables transparent, immutable, and censorship-resistant citizen petitions

;; Error constants
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-ALREADY-SIGNED (err u409))
(define-constant ERR-PETITION-EXPIRED (err u410))
(define-constant ERR-INVALID-TITLE (err u400))
(define-constant ERR-INVALID-DESCRIPTION (err u401))
(define-constant ERR-INVALID-MIN-SIGNATURES (err u402))
(define-constant ERR-INVALID-EXPIRY (err u403))
(define-constant ERR-UNAUTHORIZED (err u403))
(define-constant ERR-PETITION-INACTIVE (err u405))

;; Petition status constants
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-COMPLETED u2)
(define-constant STATUS-EXPIRED u3)

;; Configuration constants
(define-constant MAX-TITLE-LENGTH u100)
(define-constant MAX-DESCRIPTION-LENGTH u500)
(define-constant MIN-SIGNATURES-REQUIRED u1)
(define-constant MAX-SIGNATURES-REQUIRED u1000000)
(define-constant MIN-EXPIRY-BLOCKS u144) ;; ~1 day in blocks

;; Data structures
(define-data-var next-petition-id uint u1)

;; Petition data structure
(define-map petitions
  uint ;; petition-id
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    min-signatures: uint,
    expiry-block: uint,
    created-at: uint,
    status: uint,
    signature-count: uint
  }
)

;; Signature tracking - maps petition-id + signer to signature data
(define-map petition-signatures
  { petition-id: uint, signer: principal }
  {
    signed-at: uint,
    block-height: uint
  }
)

;; Petition signers list - for efficient signature retrieval
(define-map petition-signers
  { petition-id: uint, index: uint }
  principal
)

;; Track signature indices for each petition
(define-map petition-signature-indices
  uint ;; petition-id
  uint ;; current-index
)

;; Events
(define-data-var last-event-id uint u0)

;; Private helper functions

;; Validate petition title
(define-private (is-valid-title (title (string-ascii 100)))
  (and
    (> (len title) u0)
    (<= (len title) MAX-TITLE-LENGTH)
  )
)

;; Validate petition description
(define-private (is-valid-description (description (string-ascii 500)))
  (and
    (> (len description) u0)
    (<= (len description) MAX-DESCRIPTION-LENGTH)
  )
)

;; Validate minimum signatures requirement
(define-private (is-valid-min-signatures (min-signatures uint))
  (and
    (>= min-signatures MIN-SIGNATURES-REQUIRED)
    (<= min-signatures MAX-SIGNATURES-REQUIRED)
  )
)

;; Validate expiry block height
(define-private (is-valid-expiry (expiry-block uint))
  (> expiry-block (+ stacks-block-height MIN-EXPIRY-BLOCKS))
)

;; Check if petition is expired
(define-private (is-petition-expired (petition-id uint))
  (match (map-get? petitions petition-id)
    petition-data
      (>= stacks-block-height (get expiry-block petition-data))
    false
  )
)

;; Update petition status based on conditions
(define-private (update-petition-status (petition-id uint))
  (match (map-get? petitions petition-id)
    petition-data
      (let
        (
          (current-signatures (get signature-count petition-data))
          (min-required (get min-signatures petition-data))
          (is-expired (>= stacks-block-height (get expiry-block petition-data)))
          (current-status (get status petition-data))
        )
        ;; Only update if currently active
        (if (is-eq current-status STATUS-ACTIVE)
          (let
            (
              (new-status
                (if is-expired
                  STATUS-EXPIRED
                  (if (>= current-signatures min-required)
                    STATUS-COMPLETED
                    STATUS-ACTIVE
                  )
                )
              )
            )
            ;; Update status if changed
            (if (not (is-eq current-status new-status))
              (map-set petitions petition-id
                (merge petition-data { status: new-status })
              )
              true
            )
          )
          true
        )
      )
    false
  )
)

;; Add signature to petition signers list
(define-private (add-to-signers-list (petition-id uint) (signer principal))
  (let
    (
      (current-index (default-to u0 (map-get? petition-signature-indices petition-id)))
    )
    ;; Add signer to the list
    (map-set petition-signers
      { petition-id: petition-id, index: current-index }
      signer
    )
    ;; Update the index
    (map-set petition-signature-indices petition-id (+ current-index u1))
    true
  )
)

;; Public functions

;; Create a new petition
(define-public (create-petition 
    (title (string-ascii 100))
    (description (string-ascii 500))
    (min-signatures uint)
    (expiry-block uint)
  )
  (let
    (
      (petition-id (var-get next-petition-id))
    )
    ;; Validate inputs
    (asserts! (is-valid-title title) ERR-INVALID-TITLE)
    (asserts! (is-valid-description description) ERR-INVALID-DESCRIPTION)
    (asserts! (is-valid-min-signatures min-signatures) ERR-INVALID-MIN-SIGNATURES)
    (asserts! (is-valid-expiry expiry-block) ERR-INVALID-EXPIRY)
    
    ;; Create petition
    (map-set petitions petition-id
      {
        creator: tx-sender,
        title: title,
        description: description,
        min-signatures: min-signatures,
        expiry-block: expiry-block,
        created-at: stacks-block-height,
        status: STATUS-ACTIVE,
        signature-count: u0
      }
    )
    
    ;; Initialize signature index
    (map-set petition-signature-indices petition-id u0)
    
    ;; Update next petition ID
    (var-set next-petition-id (+ petition-id u1))
    
    ;; Emit event (increment event ID)
    (var-set last-event-id (+ (var-get last-event-id) u1))
    
    (ok petition-id)
  )
)

;; Sign a petition
(define-public (sign-petition (petition-id uint))
  (let
    (
      (petition-data (unwrap! (map-get? petitions petition-id) ERR-NOT-FOUND))
      (signature-key { petition-id: petition-id, signer: tx-sender })
    )
    ;; Check if petition exists and is active
    (asserts! (is-eq (get status petition-data) STATUS-ACTIVE) ERR-PETITION-INACTIVE)
    
    ;; Check if petition hasn't expired
    (asserts! (< stacks-block-height (get expiry-block petition-data)) ERR-PETITION-EXPIRED)
    
    ;; Check if user hasn't already signed
    (asserts! (is-none (map-get? petition-signatures signature-key)) ERR-ALREADY-SIGNED)
    
    ;; Add signature
    (map-set petition-signatures signature-key
      {
        signed-at: stacks-block-height,
        block-height: stacks-block-height
      }
    )
    
    ;; Add to signers list
    (add-to-signers-list petition-id tx-sender)
    
    ;; Update petition signature count
    (map-set petitions petition-id
      (merge petition-data 
        { signature-count: (+ (get signature-count petition-data) u1) }
      )
    )
    
    ;; Update petition status
    (update-petition-status petition-id)
    
    ;; Emit event
    (var-set last-event-id (+ (var-get last-event-id) u1))
    
    (ok true)
  )
)

;; Read-only functions

;; Get petition details
(define-read-only (get-petition (petition-id uint))
  (match (map-get? petitions petition-id)
    petition-data
      (begin
        ;; Update status before returning (read-only update)
        (ok petition-data)
      )
    ERR-NOT-FOUND
  )
)

;; Get current signature count for a petition
(define-read-only (get-signature-count (petition-id uint))
  (match (map-get? petitions petition-id)
    petition-data
      (ok (get signature-count petition-data))
    ERR-NOT-FOUND
  )
)

;; Check if a user has signed a petition
(define-read-only (has-signed (petition-id uint) (signer principal))
  (is-some (map-get? petition-signatures { petition-id: petition-id, signer: signer }))
)

;; Get petition status
(define-read-only (get-petition-status (petition-id uint))
  (match (map-get? petitions petition-id)
    petition-data
      (let
        (
          (current-signatures (get signature-count petition-data))
          (min-required (get min-signatures petition-data))
          (is-expired (>= stacks-block-height (get expiry-block petition-data)))
        )
        (ok
          (if is-expired
            STATUS-EXPIRED
            (if (>= current-signatures min-required)
              STATUS-COMPLETED
              STATUS-ACTIVE
            )
          )
        )
      )
    ERR-NOT-FOUND
  )
)

;; Get next petition ID
(define-read-only (get-next-petition-id)
  (var-get next-petition-id)
)

;; Check if petition is currently active
(define-read-only (is-petition-active (petition-id uint))
  (match (map-get? petitions petition-id)
    petition-data
      (and
        (is-eq (get status petition-data) STATUS-ACTIVE)
        (< stacks-block-height (get expiry-block petition-data))
      )
    false
  )
)

;; Get signature details for a specific signer
(define-read-only (get-signature-details (petition-id uint) (signer principal))
  (map-get? petition-signatures { petition-id: petition-id, signer: signer })
)

;; Get petition signer by index
(define-read-only (get-petition-signer (petition-id uint) (index uint))
  (map-get? petition-signers { petition-id: petition-id, index: index })
)

;; Get total number of signers for a petition
(define-read-only (get-total-signers (petition-id uint))
  (default-to u0 (map-get? petition-signature-indices petition-id))
)

;; Get petition creation block
(define-read-only (get-petition-creation-block (petition-id uint))
  (match (map-get? petitions petition-id)
    petition-data
      (ok (get created-at petition-data))
    ERR-NOT-FOUND
  )
)

;; Get petition creator
(define-read-only (get-petition-creator (petition-id uint))
  (match (map-get? petitions petition-id)
    petition-data
      (ok (get creator petition-data))
    ERR-NOT-FOUND
  )
)

;; Get petition expiry block
(define-read-only (get-petition-expiry (petition-id uint))
  (match (map-get? petitions petition-id)
    petition-data
      (ok (get expiry-block petition-data))
    ERR-NOT-FOUND
  )
)

;; Get minimum signatures required
(define-read-only (get-min-signatures-required (petition-id uint))
  (match (map-get? petitions petition-id)
    petition-data
      (ok (get min-signatures petition-data))
    ERR-NOT-FOUND
  )
)

;; Check if petition meets signature threshold
(define-read-only (meets-signature-threshold (petition-id uint))
  (match (map-get? petitions petition-id)
    petition-data
      (ok (>= (get signature-count petition-data) (get min-signatures petition-data)))
    ERR-NOT-FOUND
  )
)

;; title: petition-core
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

