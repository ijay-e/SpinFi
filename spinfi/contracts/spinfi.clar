;; Decentralized Lottery Contract
;; A fair and transparent lottery system with multiple prize tiers

;; Error constants
(define-constant error-lottery-not-found (err u700))
(define-constant error-lottery-ended (err u701))
(define-constant error-insufficient-funds (err u702))
(define-constant error-already-drawn (err u703))
(define-constant error-not-authorized (err u704))
(define-constant error-invalid-ticket-price (err u705))
(define-constant error-too-many-tickets (err u706))
(define-constant error-invalid-parameter (err u707))
(define-constant error-no-tickets-sold (err u708))
(define-constant error-refund-not-available (err u709))

;; Constants
(define-constant max-tickets-per-user u100)
(define-constant lottery-active u0)
(define-constant lottery-ended u1)
(define-constant lottery-drawn u2)
(define-constant min-duration u10)
(define-constant max-duration u52560)

;; Data variables
(define-data-var next-lottery-id uint u0)
(define-data-var contract-admin principal tx-sender)

;; Data maps
(define-map lottery-registry
  { lottery-id: uint }
  {
    creator: principal,
    ticket-price: uint,
    max-tickets: uint,
    tickets-sold: uint,
    end-block: uint,
    status: uint,
    prize-pool: uint,
    winner: (optional principal),
    created-at: uint
  }
)

(define-map ticket-registry
  { lottery-id: uint, ticket-number: uint }
  { owner: principal, purchased-at: uint }
)

(define-map user-ticket-registry
  { lottery-id: uint, user: principal }
  { count: uint, ticket-numbers: (list 100 uint) }
)

(define-map lottery-participant-registry
  { lottery-id: uint }
  { participants: (list 1000 principal) }
)

;; Create a new lottery
(define-public (create-lottery 
  (ticket-price uint) 
  (max-tickets uint) 
  (duration uint)
)
  (let
    (
      (lottery-id (+ (var-get next-lottery-id) u1))
      (end-block (+ block-height duration))
    )
    ;; Validate inputs
    (asserts! (> ticket-price u0) error-invalid-ticket-price)
    (asserts! (> max-tickets u0) error-invalid-parameter)
    (asserts! (<= max-tickets u10000) error-too-many-tickets)
    (asserts! (>= duration min-duration) error-invalid-parameter)
    (asserts! (<= duration max-duration) error-invalid-parameter)
    
    (map-set lottery-registry
      { lottery-id: lottery-id }
      {
        creator: tx-sender,
        ticket-price: ticket-price,
        max-tickets: max-tickets,
        tickets-sold: u0,
        end-block: end-block,
        status: lottery-active,
        prize-pool: u0,
        winner: none,
        created-at: block-height
      }
    )
    
    (var-set next-lottery-id lottery-id)
    (ok lottery-id)
  )
)

;; Buy lottery tickets
(define-public (buy-tickets (lottery-id uint) (ticket-count uint))
  (let
    (
      (lottery-data (unwrap! (map-get? lottery-registry { lottery-id: lottery-id }) error-lottery-not-found))
      (user-ticket-data (default-to { count: u0, ticket-numbers: (list) } 
        (map-get? user-ticket-registry { lottery-id: lottery-id, user: tx-sender })))
      (total-cost (* (get ticket-price lottery-data) ticket-count))
      (current-tickets (get tickets-sold lottery-data))
      (user-current-tickets (get count user-ticket-data))
      (existing-ticket-list (get ticket-numbers user-ticket-data))
      (existing-list-length (len existing-ticket-list))
    )
    ;; Validate lottery state
    (asserts! (> ticket-count u0) error-invalid-parameter)
    (asserts! (<= ticket-count u10) error-too-many-tickets)
    (asserts! (is-eq (get status lottery-data) lottery-active) error-lottery-ended)
    (asserts! (<= block-height (get end-block lottery-data)) error-lottery-ended)
    
    ;; Validate ticket availability
    (asserts! (<= (+ current-tickets ticket-count) (get max-tickets lottery-data)) error-too-many-tickets)
    (asserts! (<= (+ user-current-tickets ticket-count) max-tickets-per-user) error-too-many-tickets)
    
    ;; CRITICAL: Ensure concatenated list won't exceed 100 elements
    (asserts! (<= (+ existing-list-length ticket-count) u100) error-too-many-tickets)
    
    ;; Validate sufficient funds
    (asserts! (>= (stx-get-balance tx-sender) total-cost) error-insufficient-funds)
    
    ;; Transfer payment to contract
    (try! (stx-transfer? total-cost tx-sender (as-contract tx-sender)))
    
    ;; Generate ticket numbers and update records
    (let
      (
        (new-ticket-numbers (generate-ticket-numbers current-tickets ticket-count))
      )
      
      ;; Create individual ticket records
      (unwrap-panic (process-tickets lottery-id tx-sender new-ticket-numbers ticket-count))
      
      ;; Update user tickets with proper list concatenation
      (map-set user-ticket-registry
        { lottery-id: lottery-id, user: tx-sender }
        {
          count: (+ user-current-tickets ticket-count),
          ticket-numbers: (unwrap-panic (as-max-len? (concat existing-ticket-list new-ticket-numbers) u100))
        }
      )
      
      ;; Update lottery data
      (map-set lottery-registry
        { lottery-id: lottery-id }
        (merge lottery-data {
          tickets-sold: (+ current-tickets ticket-count),
          prize-pool: (+ (get prize-pool lottery-data) total-cost)
        })
      )
      
      (ok new-ticket-numbers)
    )
  )
)

;; Helper function to generate ticket numbers (up to 10)
(define-private (generate-ticket-numbers (start uint) (count uint))
  (if (is-eq count u1)
    (list (+ start u0))
    (if (is-eq count u2)
      (list (+ start u0) (+ start u1))
      (if (is-eq count u3)
        (list (+ start u0) (+ start u1) (+ start u2))
        (if (is-eq count u4)
          (list (+ start u0) (+ start u1) (+ start u2) (+ start u3))
          (if (is-eq count u5)
            (list (+ start u0) (+ start u1) (+ start u2) (+ start u3) (+ start u4))
            (if (is-eq count u6)
              (list (+ start u0) (+ start u1) (+ start u2) (+ start u3) (+ start u4) (+ start u5))
              (if (is-eq count u7)
                (list (+ start u0) (+ start u1) (+ start u2) (+ start u3) (+ start u4) (+ start u5) (+ start u6))
                (if (is-eq count u8)
                  (list (+ start u0) (+ start u1) (+ start u2) (+ start u3) (+ start u4) (+ start u5) (+ start u6) (+ start u7))
                  (if (is-eq count u9)
                    (list (+ start u0) (+ start u1) (+ start u2) (+ start u3) (+ start u4) (+ start u5) (+ start u6) (+ start u7) (+ start u8))
                    (list (+ start u0) (+ start u1) (+ start u2) (+ start u3) (+ start u4) (+ start u5) (+ start u6) (+ start u7) (+ start u8) (+ start u9))
                  )
                )
              )
            )
          )
        )
      )
    )
  )
)

;; Helper function to process and create ticket records
(define-private (process-tickets 
  (lottery-id uint) 
  (owner principal) 
  (ticket-numbers (list 10 uint))
  (count uint)
)
  (begin
    (if (>= count u1) (map-set ticket-registry { lottery-id: lottery-id, ticket-number: (unwrap-panic (element-at ticket-numbers u0)) } { owner: owner, purchased-at: block-height }) true)
    (if (>= count u2) (map-set ticket-registry { lottery-id: lottery-id, ticket-number: (unwrap-panic (element-at ticket-numbers u1)) } { owner: owner, purchased-at: block-height }) true)
    (if (>= count u3) (map-set ticket-registry { lottery-id: lottery-id, ticket-number: (unwrap-panic (element-at ticket-numbers u2)) } { owner: owner, purchased-at: block-height }) true)
    (if (>= count u4) (map-set ticket-registry { lottery-id: lottery-id, ticket-number: (unwrap-panic (element-at ticket-numbers u3)) } { owner: owner, purchased-at: block-height }) true)
    (if (>= count u5) (map-set ticket-registry { lottery-id: lottery-id, ticket-number: (unwrap-panic (element-at ticket-numbers u4)) } { owner: owner, purchased-at: block-height }) true)
    (if (>= count u6) (map-set ticket-registry { lottery-id: lottery-id, ticket-number: (unwrap-panic (element-at ticket-numbers u5)) } { owner: owner, purchased-at: block-height }) true)
    (if (>= count u7) (map-set ticket-registry { lottery-id: lottery-id, ticket-number: (unwrap-panic (element-at ticket-numbers u6)) } { owner: owner, purchased-at: block-height }) true)
    (if (>= count u8) (map-set ticket-registry { lottery-id: lottery-id, ticket-number: (unwrap-panic (element-at ticket-numbers u7)) } { owner: owner, purchased-at: block-height }) true)
    (if (>= count u9) (map-set ticket-registry { lottery-id: lottery-id, ticket-number: (unwrap-panic (element-at ticket-numbers u8)) } { owner: owner, purchased-at: block-height }) true)
    (if (>= count u10) (map-set ticket-registry { lottery-id: lottery-id, ticket-number: (unwrap-panic (element-at ticket-numbers u9)) } { owner: owner, purchased-at: block-height }) true)
    (ok true)
  )
)

;; Draw lottery winner
(define-public (draw-winner (lottery-id uint))
  (let
    (
      (lottery-data (unwrap! (map-get? lottery-registry { lottery-id: lottery-id }) error-lottery-not-found))
    )
    ;; Validate lottery can be drawn
    (asserts! (is-eq (get status lottery-data) lottery-active) error-already-drawn)
    (asserts! (> block-height (get end-block lottery-data)) error-lottery-ended)
    (asserts! (> (get tickets-sold lottery-data) u0) error-no-tickets-sold)
    
    (let
      (
        (tickets-sold (get tickets-sold lottery-data))
        (random-seed (+ block-height tickets-sold (unwrap-panic (get-block-info? time (- block-height u1)))))
        (winning-ticket (mod random-seed tickets-sold))
        (winner-data (unwrap! (map-get? ticket-registry { lottery-id: lottery-id, ticket-number: winning-ticket }) error-lottery-not-found))
        (winner (get owner winner-data))
        (prize-amount (get prize-pool lottery-data))
      )
      
      ;; Validate winner data exists
      (asserts! (> prize-amount u0) error-insufficient-funds)
      
      ;; Transfer prize to winner
      (try! (as-contract (stx-transfer? prize-amount tx-sender winner)))
      
      ;; Update lottery status
      (map-set lottery-registry
        { lottery-id: lottery-id }
        (merge lottery-data {
          status: lottery-drawn,
          winner: (some winner)
        })
      )
      
      (ok winner)
    )
  )
)

;; End lottery early (creator only)
(define-public (end-lottery (lottery-id uint))
  (let
    (
      (lottery-data (unwrap! (map-get? lottery-registry { lottery-id: lottery-id }) error-lottery-not-found))
    )
    ;; Validate authorization and state
    (asserts! (is-eq tx-sender (get creator lottery-data)) error-not-authorized)
    (asserts! (is-eq (get status lottery-data) lottery-active) error-already-drawn)
    
    (map-set lottery-registry
      { lottery-id: lottery-id }
      (merge lottery-data { status: lottery-ended, end-block: block-height })
    )
    
    (ok true)
  )
)

;; Refund tickets (if lottery cancelled by creator)
(define-public (claim-refund (lottery-id uint))
  (let
    (
      (lottery-data (unwrap! (map-get? lottery-registry { lottery-id: lottery-id }) error-lottery-not-found))
      (user-ticket-data (unwrap! (map-get? user-ticket-registry { lottery-id: lottery-id, user: tx-sender }) error-lottery-not-found))
      (ticket-count (get count user-ticket-data))
      (refund-amount (* ticket-count (get ticket-price lottery-data)))
    )
    ;; Validate refund conditions
    (asserts! (is-eq (get status lottery-data) lottery-ended) error-refund-not-available)
    (asserts! (is-none (get winner lottery-data)) error-already-drawn)
    (asserts! (> ticket-count u0) error-lottery-not-found)
    (asserts! (> refund-amount u0) error-insufficient-funds)
    
    ;; Validate contract has sufficient balance
    (asserts! (>= (stx-get-balance (as-contract tx-sender)) refund-amount) error-insufficient-funds)
    
    ;; Transfer refund
    (try! (as-contract (stx-transfer? refund-amount tx-sender tx-sender)))
    
    ;; Clear user tickets
    (map-delete user-ticket-registry { lottery-id: lottery-id, user: tx-sender })
    
    (ok refund-amount)
  )
)

;; Read-only functions
(define-read-only (get-lottery (lottery-id uint))
  (map-get? lottery-registry { lottery-id: lottery-id })
)

(define-read-only (get-ticket (lottery-id uint) (ticket-number uint))
  (map-get? ticket-registry { lottery-id: lottery-id, ticket-number: ticket-number })
)

(define-read-only (get-user-tickets (lottery-id uint) (user principal))
  (map-get? user-ticket-registry { lottery-id: lottery-id, user: user })
)

(define-read-only (get-lottery-count)
  (var-get next-lottery-id)
)

(define-read-only (is-lottery-active (lottery-id uint))
  (match (map-get? lottery-registry { lottery-id: lottery-id })
    lottery-data 
      (and 
        (is-eq (get status lottery-data) lottery-active)
        (<= block-height (get end-block lottery-data))
      )
    false
  )
)

(define-read-only (can-draw-winner (lottery-id uint))
  (match (map-get? lottery-registry { lottery-id: lottery-id })
    lottery-data 
      (and 
        (is-eq (get status lottery-data) lottery-active)
        (> block-height (get end-block lottery-data))
        (> (get tickets-sold lottery-data) u0)
      )
    false
  )
)

(define-read-only (get-lottery-stats (lottery-id uint))
  (match (map-get? lottery-registry { lottery-id: lottery-id })
    lottery-data 
      {
        tickets-remaining: (- (get max-tickets lottery-data) (get tickets-sold lottery-data)),
        time-remaining: (if (> (get end-block lottery-data) block-height) 
          (- (get end-block lottery-data) block-height) 
          u0),
        prize-pool: (get prize-pool lottery-data),
        tickets-sold: (get tickets-sold lottery-data)
      }
    { tickets-remaining: u0, time-remaining: u0, prize-pool: u0, tickets-sold: u0 }
  )
)

;; Get admin
(define-read-only (get-admin)
  (var-get contract-admin)
)

;; Update admin (admin only)
(define-public (set-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) error-not-authorized)
    (var-set contract-admin new-admin)
    (ok true)
  )
)