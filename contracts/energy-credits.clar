;; title: energy-credits
;; version: 1.0.0
;; summary: Energy credit management and verification system
;; description: Handles registration, validation, and transfer of renewable energy credits

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-authorized (err u201))
(define-constant err-invalid-producer (err u202))
(define-constant err-insufficient-credits (err u203))
(define-constant err-invalid-amount (err u204))
(define-constant err-producer-exists (err u205))
(define-constant err-not-found (err u206))
(define-constant err-invalid-energy-type (err u207))
(define-constant err-transfer-failed (err u208))
(define-constant err-self-transfer (err u209))

;; Data Variables
(define-data-var producer-count uint u0)
(define-data-var total-credits-issued uint u0)
(define-data-var verification-threshold uint u100) ;; Minimum credits for verification

;; Data Maps
(define-map energy-producers
  { producer: principal }
  {
    name: (string-ascii 50),
    energy-type: (string-ascii 20),
    capacity: uint,
    total-produced: uint,
    is-verified: bool,
    registration-block: uint
  }
)

(define-map producer-credits
  { producer: principal }
  { available: uint, locked: uint, total-issued: uint }
)

(define-map credit-transfers
  { transfer-id: uint }
  {
    from: principal,
    to: principal,
    amount: uint,
    timestamp: uint,
    energy-type: (string-ascii 20)
  }
)

(define-map transfer-history
  { user: principal, index: uint }
  { transfer-id: uint }
)

(define-map transfer-count
  { user: principal }
  { count: uint }
)

(define-map verified-producers
  { index: uint }
  { producer: principal }
)

(define-data-var transfer-nonce uint u0)
(define-data-var verified-producer-count uint u0)

;; Public Functions

;; Register as an energy producer
(define-public (register-producer (name (string-ascii 50)) (energy-type (string-ascii 20)) (capacity uint))
  (let
    (
      (sender tx-sender)
    )
    (asserts! (is-none (map-get? energy-producers { producer: sender })) err-producer-exists)
    (asserts! (> capacity u0) err-invalid-amount)
    
    (map-set energy-producers
      { producer: sender }
      {
        name: name,
        energy-type: energy-type,
        capacity: capacity,
        total-produced: u0,
        is-verified: false,
        registration-block: stacks-block-height
      }
    )
    
    (map-set producer-credits
      { producer: sender }
      { available: u0, locked: u0, total-issued: u0 }
    )
    
    (var-set producer-count (+ (var-get producer-count) u1))
    (ok true)
  )
)

;; Issue new energy credits (only for registered producers)
(define-public (issue-credits (amount uint))
  (let
    (
      (sender tx-sender)
      (producer (unwrap! (map-get? energy-producers { producer: sender }) err-invalid-producer))
      (credits (unwrap! (map-get? producer-credits { producer: sender }) err-not-found))
    )
    (asserts! (> amount u0) err-invalid-amount)
    
    (map-set producer-credits
      { producer: sender }
      {
        available: (+ (get available credits) amount),
        locked: (get locked credits),
        total-issued: (+ (get total-issued credits) amount)
      }
    )
    
    (map-set energy-producers
      { producer: sender }
      (merge producer { total-produced: (+ (get total-produced producer) amount) })
    )
    
    (var-set total-credits-issued (+ (var-get total-credits-issued) amount))
    (ok true)
  )
)

;; Transfer credits between users
(define-public (transfer-credits (recipient principal) (amount uint))
  (let
    (
      (sender tx-sender)
      (sender-credits (unwrap! (map-get? producer-credits { producer: sender }) err-insufficient-credits))
      (recipient-credits (default-to { available: u0, locked: u0, total-issued: u0 } (map-get? producer-credits { producer: recipient })))
      (sender-info (unwrap! (map-get? energy-producers { producer: sender }) err-invalid-producer))
      (new-transfer-id (+ (var-get transfer-nonce) u1))
      (sender-count (default-to u0 (get count (map-get? transfer-count { user: sender }))))
      (recipient-count (default-to u0 (get count (map-get? transfer-count { user: recipient }))))
    )
    (asserts! (not (is-eq sender recipient)) err-self-transfer)
    (asserts! (>= (get available sender-credits) amount) err-insufficient-credits)
    (asserts! (> amount u0) err-invalid-amount)
    
    (map-set producer-credits
      { producer: sender }
      {
        available: (- (get available sender-credits) amount),
        locked: (get locked sender-credits),
        total-issued: (get total-issued sender-credits)
      }
    )
    
    (map-set producer-credits
      { producer: recipient }
      {
        available: (+ (get available recipient-credits) amount),
        locked: (get locked recipient-credits),
        total-issued: (get total-issued recipient-credits)
      }
    )
    
    (map-set credit-transfers
      { transfer-id: new-transfer-id }
      {
        from: sender,
        to: recipient,
        amount: amount,
        timestamp: stacks-block-height,
        energy-type: (get energy-type sender-info)
      }
    )
    
    (map-set transfer-history
      { user: sender, index: sender-count }
      { transfer-id: new-transfer-id }
    )
    
    (map-set transfer-history
      { user: recipient, index: recipient-count }
      { transfer-id: new-transfer-id }
    )
    
    (map-set transfer-count
      { user: sender }
      { count: (+ sender-count u1) }
    )
    
    (map-set transfer-count
      { user: recipient }
      { count: (+ recipient-count u1) }
    )
    
    (var-set transfer-nonce new-transfer-id)
    (ok true)
  )
)

;; Lock credits for auction
(define-public (lock-credits (amount uint))
  (let
    (
      (sender tx-sender)
      (credits (unwrap! (map-get? producer-credits { producer: sender }) err-not-found))
    )
    (asserts! (>= (get available credits) amount) err-insufficient-credits)
    (asserts! (> amount u0) err-invalid-amount)
    
    (map-set producer-credits
      { producer: sender }
      {
        available: (- (get available credits) amount),
        locked: (+ (get locked credits) amount),
        total-issued: (get total-issued credits)
      }
    )
    
    (ok true)
  )
)

;; Unlock credits after auction
(define-public (unlock-credits (amount uint))
  (let
    (
      (sender tx-sender)
      (credits (unwrap! (map-get? producer-credits { producer: sender }) err-not-found))
    )
    (asserts! (>= (get locked credits) amount) err-insufficient-credits)
    (asserts! (> amount u0) err-invalid-amount)
    
    (map-set producer-credits
      { producer: sender }
      {
        available: (+ (get available credits) amount),
        locked: (- (get locked credits) amount),
        total-issued: (get total-issued credits)
      }
    )
    
    (ok true)
  )
)

;; Verify producer (only contract owner)
(define-public (verify-producer (producer principal))
  (let
    (
      (producer-info (unwrap! (map-get? energy-producers { producer: producer }) err-not-found))
      (current-verified-count (var-get verified-producer-count))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (get is-verified producer-info)) err-producer-exists)
    
    (map-set energy-producers
      { producer: producer }
      (merge producer-info { is-verified: true })
    )
    
    (map-set verified-producers
      { index: current-verified-count }
      { producer: producer }
    )
    
    (var-set verified-producer-count (+ current-verified-count u1))
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-producer-info (producer principal))
  (ok (map-get? energy-producers { producer: producer }))
)

(define-read-only (get-producer-credits (producer principal))
  (ok (map-get? producer-credits { producer: producer }))
)

(define-read-only (get-transfer (transfer-id uint))
  (ok (map-get? credit-transfers { transfer-id: transfer-id }))
)

(define-read-only (get-producer-count)
  (ok (var-get producer-count))
)

(define-read-only (get-total-credits-issued)
  (ok (var-get total-credits-issued))
)

(define-read-only (get-verified-producer-count)
  (ok (var-get verified-producer-count))
)

(define-read-only (is-producer-verified (producer principal))
  (match (map-get? energy-producers { producer: producer })
    producer-info (ok (get is-verified producer-info))
    (ok false)
  )
)

(define-read-only (get-available-credits (producer principal))
  (match (map-get? producer-credits { producer: producer })
    credits (ok (get available credits))
    (ok u0)
  )
)

