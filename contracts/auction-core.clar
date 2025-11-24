;; title: auction-core
;; version: 1.0.0
;; summary: Core auction system for renewable energy credits
;; description: Manages credit minting, auctions, automated clearing prices, and periodic settlement

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-auction-closed (err u104))
(define-constant err-auction-active (err u105))
(define-constant err-insufficient-balance (err u106))
(define-constant err-invalid-bid (err u107))
(define-constant err-already-settled (err u108))
(define-constant err-not-winner (err u109))
(define-constant err-invalid-price (err u110))

;; Data Variables
(define-data-var auction-nonce uint u0)
(define-data-var credit-nonce uint u0)
(define-data-var min-auction-duration uint u144) ;; ~1 day in blocks
(define-data-var settlement-fee-percent uint u2) ;; 2% fee

;; Data Maps
(define-map energy-credits
  { credit-id: uint }
  {
    owner: principal,
    amount: uint,
    energy-type: (string-ascii 20),
    created-at: uint,
    is-locked: bool
  }
)

(define-map credit-balances
  { owner: principal, credit-id: uint }
  { balance: uint }
)

(define-map auctions
  { auction-id: uint }
  {
    seller: principal,
    credit-id: uint,
    amount: uint,
    min-price: uint,
    start-block: uint,
    end-block: uint,
    total-bids: uint,
    clearing-price: uint,
    is-settled: bool,
    is-active: bool
  }
)

(define-map bids
  { auction-id: uint, bidder: principal }
  {
    amount: uint,
    price-per-unit: uint,
    timestamp: uint,
    is-winner: bool,
    is-refunded: bool
  }
)

(define-map user-auctions
  { user: principal, index: uint }
  { auction-id: uint }
)

(define-map user-auction-count
  { user: principal }
  { count: uint }
)

;; Public Functions

;; Mint new energy credits
(define-public (mint-energy-credit (amount uint) (energy-type (string-ascii 20)))
  (let
    (
      (new-credit-id (+ (var-get credit-nonce) u1))
      (sender tx-sender)
    )
    (asserts! (> amount u0) err-invalid-amount)
    (map-set energy-credits
      { credit-id: new-credit-id }
      {
        owner: sender,
        amount: amount,
        energy-type: energy-type,
        created-at: stacks-block-height,
        is-locked: false
      }
    )
    (map-set credit-balances
      { owner: sender, credit-id: new-credit-id }
      { balance: amount }
    )
    (var-set credit-nonce new-credit-id)
    (ok new-credit-id)
  )
)

;; Create a new auction
(define-public (create-auction (credit-id uint) (amount uint) (min-price uint) (duration uint))
  (let
    (
      (new-auction-id (+ (var-get auction-nonce) u1))
      (sender tx-sender)
      (credit-balance (default-to u0 (get balance (map-get? credit-balances { owner: sender, credit-id: credit-id }))))
      (user-count (default-to u0 (get count (map-get? user-auction-count { user: sender }))))
    )
    (asserts! (>= credit-balance amount) err-insufficient-balance)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (> min-price u0) err-invalid-price)
    (asserts! (>= duration (var-get min-auction-duration)) err-invalid-amount)
    
    (map-set auctions
      { auction-id: new-auction-id }
      {
        seller: sender,
        credit-id: credit-id,
        amount: amount,
        min-price: min-price,
        start-block: stacks-block-height,
        end-block: (+ stacks-block-height duration),
        total-bids: u0,
        clearing-price: u0,
        is-settled: false,
        is-active: true
      }
    )
    
    (map-set credit-balances
      { owner: sender, credit-id: credit-id }
      { balance: (- credit-balance amount) }
    )
    
    (map-set user-auctions
      { user: sender, index: user-count }
      { auction-id: new-auction-id }
    )
    
    (map-set user-auction-count
      { user: sender }
      { count: (+ user-count u1) }
    )
    
    (var-set auction-nonce new-auction-id)
    (ok new-auction-id)
  )
)

;; Place a bid on an auction
(define-public (place-bid (auction-id uint) (amount uint) (price-per-unit uint))
  (let
    (
      (auction (unwrap! (map-get? auctions { auction-id: auction-id }) err-not-found))
      (sender tx-sender)
      (total-cost (* amount price-per-unit))
    )
    (asserts! (get is-active auction) err-auction-closed)
    (asserts! (<= stacks-block-height (get end-block auction)) err-auction-closed)
    (asserts! (>= price-per-unit (get min-price auction)) err-invalid-bid)
    (asserts! (<= amount (get amount auction)) err-invalid-amount)
    (asserts! (> amount u0) err-invalid-amount)
    
    (try! (stx-transfer? total-cost sender (as-contract tx-sender)))
    
    (map-set bids
      { auction-id: auction-id, bidder: sender }
      {
        amount: amount,
        price-per-unit: price-per-unit,
        timestamp: stacks-block-height,
        is-winner: false,
        is-refunded: false
      }
    )
    
    (map-set auctions
      { auction-id: auction-id }
      (merge auction { total-bids: (+ (get total-bids auction) u1) })
    )
    
    (ok true)
  )
)

;; Settle an auction and determine winners
(define-public (settle-auction (auction-id uint))
  (let
    (
      (auction (unwrap! (map-get? auctions { auction-id: auction-id }) err-not-found))
      (sender tx-sender)
    )
    (asserts! (> stacks-block-height (get end-block auction)) err-auction-active)
    (asserts! (not (get is-settled auction)) err-already-settled)
    
    (map-set auctions
      { auction-id: auction-id }
      (merge auction {
        is-settled: true,
        is-active: false,
        clearing-price: (get min-price auction)
      })
    )
    
    (ok true)
  )
)

;; Claim credits after winning an auction
(define-public (claim-credits (auction-id uint))
  (let
    (
      (auction (unwrap! (map-get? auctions { auction-id: auction-id }) err-not-found))
      (sender tx-sender)
      (bid (unwrap! (map-get? bids { auction-id: auction-id, bidder: sender }) err-not-found))
      (current-balance (default-to u0 (get balance (map-get? credit-balances { owner: sender, credit-id: (get credit-id auction) }))))
    )
    (asserts! (get is-settled auction) err-auction-active)
    (asserts! (>= (get price-per-unit bid) (get clearing-price auction)) err-not-winner)
    
    (map-set credit-balances
      { owner: sender, credit-id: (get credit-id auction) }
      { balance: (+ current-balance (get amount bid)) }
    )
    
    (ok true)
  )
)

;; Cancel an active auction (only by seller before any bids)
(define-public (cancel-auction (auction-id uint))
  (let
    (
      (auction (unwrap! (map-get? auctions { auction-id: auction-id }) err-not-found))
      (sender tx-sender)
      (seller-balance (default-to u0 (get balance (map-get? credit-balances { owner: sender, credit-id: (get credit-id auction) }))))
    )
    (asserts! (is-eq sender (get seller auction)) err-unauthorized)
    (asserts! (get is-active auction) err-auction-closed)
    (asserts! (is-eq (get total-bids auction) u0) err-invalid-amount)
    
    (map-set auctions
      { auction-id: auction-id }
      (merge auction { is-active: false })
    )
    
    (map-set credit-balances
      { owner: sender, credit-id: (get credit-id auction) }
      { balance: (+ seller-balance (get amount auction)) }
    )
    
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-auction (auction-id uint))
  (ok (map-get? auctions { auction-id: auction-id }))
)

(define-read-only (get-bid (auction-id uint) (bidder principal))
  (ok (map-get? bids { auction-id: auction-id, bidder: bidder }))
)

(define-read-only (get-credit-balance (owner principal) (credit-id uint))
  (ok (map-get? credit-balances { owner: owner, credit-id: credit-id }))
)

(define-read-only (get-energy-credit (credit-id uint))
  (ok (map-get? energy-credits { credit-id: credit-id }))
)

(define-read-only (get-auction-count)
  (ok (var-get auction-nonce))
)

(define-read-only (get-credit-count)
  (ok (var-get credit-nonce))
)

(define-read-only (is-auction-active (auction-id uint))
  (match (map-get? auctions { auction-id: auction-id })
    auction (ok (and (get is-active auction) (<= stacks-block-height (get end-block auction))))
    (ok false)
  )
)

