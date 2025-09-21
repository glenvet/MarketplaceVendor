
;; title: MarketplaceVendor
;; version: 1.0.0
;; summary: Address reputation system for marketplace seller trustworthiness scoring
;; description: A smart contract that tracks vendor reputation based on transaction history,
;;              customer feedback, and various metrics to provide trustworthiness scores

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-INVALID-RATING (err u102))
(define-constant ERR-VENDOR-NOT-REGISTERED (err u103))
(define-constant ERR-ALREADY-RATED (err u104))
(define-constant ERR-INVALID-AMOUNT (err u105))
(define-constant ERR-UNAUTHORIZED (err u106))

;; Minimum rating (1) and maximum rating (5)
(define-constant MIN-RATING u1)
(define-constant MAX-RATING u5)

;; Reputation thresholds
(define-constant TRUSTED-THRESHOLD u80)
(define-constant VERIFIED-THRESHOLD u60)

;; data vars
(define-data-var contract-active bool true)
(define-data-var total-vendors uint u0)

;; data maps

;; Vendor profile information
(define-map vendors
  { vendor: principal }
  {
    registered-at: uint,
    total-transactions: uint,
    successful-transactions: uint,
    total-volume: uint,
    reputation-score: uint,
    is-active: bool,
    verification-level: (string-ascii 20)
  }
)

;; Transaction records for reputation calculation
(define-map transactions
  { tx-id: uint }
  {
    vendor: principal,
    buyer: principal,
    amount: uint,
    timestamp: uint,
    rating: uint,
    feedback: (string-ascii 500),
    is-disputed: bool
  }
)

;; Feedback mapping to prevent duplicate ratings per transaction
(define-map transaction-feedback
  { vendor: principal, buyer: principal, tx-id: uint }
  { has-rated: bool }
)

;; Admin addresses for contract management
(define-map admins
  { admin: principal }
  { is-admin: bool }
)

;; Transaction counter
(define-data-var next-tx-id uint u1)

;; public functions

;; Initialize contract owner as admin
(map-set admins { admin: CONTRACT-OWNER } { is-admin: true })

;; Register as a vendor
(define-public (register-vendor)
  (let (
    (vendor tx-sender)
    (current-block block-height)
  )
    (asserts! (var-get contract-active) (err u107))
    (asserts! (is-none (map-get? vendors { vendor: vendor })) (err u108))

    (map-set vendors
      { vendor: vendor }
      {
        registered-at: current-block,
        total-transactions: u0,
        successful-transactions: u0,
        total-volume: u0,
        reputation-score: u50, ;; Start with neutral score
        is-active: true,
        verification-level: "basic"
      }
    )

    (var-set total-vendors (+ (var-get total-vendors) u1))
    (ok vendor)
  )
)

;; Record a transaction (can be called by vendor or authorized party)
(define-public (record-transaction (vendor principal) (buyer principal) (amount uint))
  (let (
    (tx-id (var-get next-tx-id))
    (vendor-data (unwrap! (map-get? vendors { vendor: vendor }) ERR-VENDOR-NOT-REGISTERED))
  )
    (asserts! (var-get contract-active) (err u107))
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (get is-active vendor-data) (err u109))

    ;; Record the transaction
    (map-set transactions
      { tx-id: tx-id }
      {
        vendor: vendor,
        buyer: buyer,
        amount: amount,
        timestamp: block-height,
        rating: u0, ;; Rating will be set when feedback is provided
        feedback: "",
        is-disputed: false
      }
    )

    ;; Update vendor transaction count and volume
    (map-set vendors
      { vendor: vendor }
      (merge vendor-data {
        total-transactions: (+ (get total-transactions vendor-data) u1),
        total-volume: (+ (get total-volume vendor-data) amount)
      })
    )

    (var-set next-tx-id (+ tx-id u1))
    (ok tx-id)
  )
)

;; Submit feedback and rating for a transaction
(define-public (submit-feedback (tx-id uint) (rating uint) (feedback (string-ascii 500)))
  (let (
    (transaction (unwrap! (map-get? transactions { tx-id: tx-id }) ERR-NOT-FOUND))
    (vendor (get vendor transaction))
    (buyer (get buyer transaction))
    (vendor-data (unwrap! (map-get? vendors { vendor: vendor }) ERR-VENDOR-NOT-REGISTERED))
  )
    (asserts! (var-get contract-active) (err u107))
    (asserts! (is-eq tx-sender buyer) ERR-UNAUTHORIZED)
    (asserts! (and (>= rating MIN-RATING) (<= rating MAX-RATING)) ERR-INVALID-RATING)
    (asserts! (is-none (map-get? transaction-feedback { vendor: vendor, buyer: buyer, tx-id: tx-id })) ERR-ALREADY-RATED)

    ;; Update transaction with rating and feedback
    (map-set transactions
      { tx-id: tx-id }
      (merge transaction {
        rating: rating,
        feedback: feedback
      })
    )

    ;; Mark as rated to prevent duplicate ratings
    (map-set transaction-feedback
      { vendor: vendor, buyer: buyer, tx-id: tx-id }
      { has-rated: true }
    )

    ;; Update successful transactions if rating is good (3 or above)
    (if (>= rating u3)
      (map-set vendors
        { vendor: vendor }
        (merge vendor-data {
          successful-transactions: (+ (get successful-transactions vendor-data) u1)
        })
      )
      true
    )

    ;; Recalculate reputation score
    (unwrap! (update-reputation-score vendor) (err u110))
    (ok true)
  )
)

;; Admin function to add new admin
(define-public (add-admin (new-admin principal))
  (begin
    (asserts! (is-admin tx-sender) ERR-OWNER-ONLY)
    (map-set admins { admin: new-admin } { is-admin: true })
    (ok true)
  )
)

;; Admin function to remove admin
(define-public (remove-admin (admin principal))
  (begin
    (asserts! (is-admin tx-sender) ERR-OWNER-ONLY)
    (asserts! (not (is-eq admin CONTRACT-OWNER)) (err u111)) ;; Cannot remove contract owner
    (map-delete admins { admin: admin })
    (ok true)
  )
)

;; Admin function to update vendor verification level
(define-public (update-verification-level (vendor principal) (level (string-ascii 20)))
  (let (
    (vendor-data (unwrap! (map-get? vendors { vendor: vendor }) ERR-VENDOR-NOT-REGISTERED))
  )
    (asserts! (is-admin tx-sender) ERR-OWNER-ONLY)
    (map-set vendors
      { vendor: vendor }
      (merge vendor-data { verification-level: level })
    )
    (ok true)
  )
)

;; Admin function to pause/unpause contract
(define-public (set-contract-active (active bool))
  (begin
    (asserts! (is-admin tx-sender) ERR-OWNER-ONLY)
    (var-set contract-active active)
    (ok active)
  )
)

;; Admin function to dispute a transaction
(define-public (dispute-transaction (tx-id uint))
  (let (
    (transaction (unwrap! (map-get? transactions { tx-id: tx-id }) ERR-NOT-FOUND))
  )
    (asserts! (is-admin tx-sender) ERR-OWNER-ONLY)
    (map-set transactions
      { tx-id: tx-id }
      (merge transaction { is-disputed: true })
    )
    (ok true)
  )
)

;; read only functions

;; Get vendor information
(define-read-only (get-vendor-info (vendor principal))
  (map-get? vendors { vendor: vendor })
)

;; Get vendor reputation score
(define-read-only (get-reputation-score (vendor principal))
  (match (map-get? vendors { vendor: vendor })
    vendor-data (ok (get reputation-score vendor-data))
    ERR-VENDOR-NOT-REGISTERED
  )
)

;; Get vendor trust level based on reputation score
(define-read-only (get-trust-level (vendor principal))
  (match (map-get? vendors { vendor: vendor })
    vendor-data
      (let ((reputation-score (get reputation-score vendor-data)))
        (if (>= reputation-score TRUSTED-THRESHOLD)
          (ok "trusted")
          (if (>= reputation-score VERIFIED-THRESHOLD)
            (ok "verified")
            (ok "basic")
          )
        )
      )
    ERR-VENDOR-NOT-REGISTERED
  )
)

;; Get transaction details
(define-read-only (get-transaction (tx-id uint))
  (map-get? transactions { tx-id: tx-id })
)

;; Check if user is admin
(define-read-only (is-admin (user principal))
  (default-to false (get is-admin (map-get? admins { admin: user })))
)

;; Get contract status
(define-read-only (get-contract-status)
  {
    active: (var-get contract-active),
    total-vendors: (var-get total-vendors),
    next-tx-id: (var-get next-tx-id)
  }
)

;; Check if vendor is registered
(define-read-only (is-vendor-registered (vendor principal))
  (is-some (map-get? vendors { vendor: vendor }))
)

;; Get vendor success rate
(define-read-only (get-success-rate (vendor principal))
  (match (map-get? vendors { vendor: vendor })
    vendor-data
      (let (
        (total-tx (get total-transactions vendor-data))
        (successful-tx (get successful-transactions vendor-data))
      )
        (if (> total-tx u0)
          (ok (/ (* successful-tx u100) total-tx))
          (ok u0)
        )
      )
    ERR-VENDOR-NOT-REGISTERED
  )
)

;; private functions

;; Helper function to get minimum of two values
(define-private (get-min (a uint) (b uint))
  (if (<= a b) a b)
)

;; Calculate and update reputation score based on various factors
(define-private (update-reputation-score (vendor principal))
  (let (
    (vendor-data (unwrap! (map-get? vendors { vendor: vendor }) ERR-VENDOR-NOT-REGISTERED))
    (total-tx (get total-transactions vendor-data))
    (successful-tx (get successful-transactions vendor-data))
    (total-volume (get total-volume vendor-data))
  )
    (if (> total-tx u0)
      (let (
        ;; Calculate success rate (0-100)
        (success-rate (/ (* successful-tx u100) total-tx))
        ;; Base score from success rate (weighted 70%)
        (base-score (/ (* success-rate u70) u100))
        ;; Volume bonus (up to 20 points for high volume)
        (volume-bonus (get-min u20 (/ total-volume u1000)))
        ;; Transaction count bonus (up to 10 points for high activity)
        (activity-bonus (get-min u10 (/ total-tx u10)))
        ;; Calculate final score (max 100)
        (final-score (get-min u100 (+ base-score volume-bonus activity-bonus)))
      )
        (map-set vendors
          { vendor: vendor }
          (merge vendor-data { reputation-score: final-score })
        )
        (ok final-score)
      )
      (ok u50) ;; Return neutral score if no transactions
    )
  )
)
