;; NGO Volunteer Payroll System
;; A comprehensive smart contract for managing volunteer payments, stipends, and reimbursements

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-volunteer-inactive (err u105))
(define-constant err-unauthorized (err u106))
(define-constant err-already-paid (err u107))
(define-constant err-invalid-status (err u108))
(define-constant err-contract-paused (err u109))
(define-constant err-invalid-tier (err u110))
(define-constant err-payment-too-soon (err u111))

;; Minimum blocks between payments (approximately 30 days)
(define-constant min-payment-interval u4320)

;; Data Variables
(define-data-var treasury-balance uint u0)
(define-data-var total-volunteers uint u0)
(define-data-var total-disbursed uint u0)
(define-data-var next-reimbursement-id uint u1)
(define-data-var contract-paused bool false)
(define-data-var payment-cycle uint u0)

;; Compensation tiers (in microSTX)
(define-map compensation-tiers
  uint
  uint
)

;; Volunteer data structure
(define-map volunteers
  principal
  {
    volunteer-id: uint,
    compensation-tier: uint,
    is-active: bool,
    total-received: uint,
    last-payment-block: uint,
    registration-block: uint,
    payment-count: uint
  }
)

;; Reimbursement request structure
(define-map reimbursements
  uint
  {
    requester: principal,
    amount: uint,
    description: (string-ascii 256),
    status: (string-ascii 20),
    request-block: uint,
    processed-block: uint,
    processor: (optional principal)
  }
)

;; Payment history
(define-map payment-history
  {volunteer: principal, payment-id: uint}
  {
    amount: uint,
    payment-type: (string-ascii 50),
    payment-block: uint,
    cycle: uint
  }
)

;; Volunteer payment counter
(define-map volunteer-payment-counter
  principal
  uint
)

;; Initialize compensation tiers
(map-set compensation-tiers u1 u1000000) ;; Tier 1: 1 STX
(map-set compensation-tiers u2 u2000000) ;; Tier 2: 2 STX
(map-set compensation-tiers u3 u3500000) ;; Tier 3: 3.5 STX
(map-set compensation-tiers u4 u5000000) ;; Tier 4: 5 STX
(map-set compensation-tiers u5 u7500000) ;; Tier 5: 7.5 STX

;; Private Functions

(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (check-not-paused)
  (not (var-get contract-paused))
)

(define-private (increment-payment-counter (volunteer principal))
  (let
    (
      (current-count (default-to u0 (map-get? volunteer-payment-counter volunteer)))
    )
    (map-set volunteer-payment-counter volunteer (+ current-count u1))
    (+ current-count u1)
  )
)

(define-private (get-payment-counter (volunteer principal))
  (default-to u0 (map-get? volunteer-payment-counter volunteer))
)

;; Read-only Functions

(define-read-only (get-volunteer-info (volunteer principal))
  (map-get? volunteers volunteer)
)

(define-read-only (get-reimbursement-info (reimbursement-id uint))
  (map-get? reimbursements reimbursement-id)
)

(define-read-only (get-payment-info (volunteer principal) (payment-id uint))
  (map-get? payment-history {volunteer: volunteer, payment-id: payment-id})
)

(define-read-only (get-treasury-balance)
  (ok (var-get treasury-balance))
)

(define-read-only (get-total-volunteers)
  (ok (var-get total-volunteers))
)

(define-read-only (get-total-disbursed)
  (ok (var-get total-disbursed))
)

(define-read-only (get-compensation-tier-amount (tier uint))
  (map-get? compensation-tiers tier)
)

(define-read-only (is-volunteer-registered (volunteer principal))
  (is-some (map-get? volunteers volunteer))
)

(define-read-only (get-contract-status)
  (ok {
    paused: (var-get contract-paused),
    treasury: (var-get treasury-balance),
    total-volunteers: (var-get total-volunteers),
    total-disbursed: (var-get total-disbursed),
    current-cycle: (var-get payment-cycle)
  })
)

(define-read-only (can-receive-payment (volunteer principal) (current-block uint))
  (match (map-get? volunteers volunteer)
    volunteer-data
      (let
        (
          (blocks-since-last-payment (- current-block (get last-payment-block volunteer-data)))
        )
        (ok (and 
          (get is-active volunteer-data)
          (>= blocks-since-last-payment min-payment-interval)
        ))
      )
    (ok false)
  )
)

;; Public Functions - Administrative

(define-public (deposit-to-treasury (amount uint))
  (begin
    (asserts! (check-not-paused) err-contract-paused)
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set treasury-balance (+ (var-get treasury-balance) amount))
    (ok true)
  )
)

(define-public (register-volunteer (volunteer principal) (tier uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (check-not-paused) err-contract-paused)
    (asserts! (is-none (map-get? volunteers volunteer)) err-already-exists)
    (asserts! (and (>= tier u1) (<= tier u5)) err-invalid-tier)
    (let
      (
        (new-volunteer-id (+ (var-get total-volunteers) u1))
      )
      (map-set volunteers volunteer {
        volunteer-id: new-volunteer-id,
        compensation-tier: tier,
        is-active: true,
        total-received: u0,
        last-payment-block: u0,
        registration-block: burn-block-height,
        payment-count: u0
      })
      (var-set total-volunteers new-volunteer-id)
      (ok new-volunteer-id)
    )
  )
)

(define-public (update-volunteer-tier (volunteer principal) (new-tier uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (check-not-paused) err-contract-paused)
    (asserts! (and (>= new-tier u1) (<= new-tier u5)) err-invalid-tier)
    (match (map-get? volunteers volunteer)
      volunteer-data
        (begin
          (map-set volunteers volunteer (merge volunteer-data {compensation-tier: new-tier}))
          (ok true)
        )
      err-not-found
    )
  )
)

(define-public (toggle-volunteer-status (volunteer principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (check-not-paused) err-contract-paused)
    (match (map-get? volunteers volunteer)
      volunteer-data
        (begin
          (map-set volunteers volunteer 
            (merge volunteer-data {is-active: (not (get is-active volunteer-data))}))
          (ok true)
        )
      err-not-found
    )
  )
)

(define-public (update-compensation-tier (tier uint) (amount uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (and (>= tier u1) (<= tier u5)) err-invalid-tier)
    (asserts! (> amount u0) err-invalid-amount)
    (map-set compensation-tiers tier amount)
    (ok true)
  )
)

(define-public (pause-contract)
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (unpause-contract)
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

(define-public (emergency-withdraw (amount uint) (recipient principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (<= amount (var-get treasury-balance)) err-insufficient-balance)
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    (var-set treasury-balance (- (var-get treasury-balance) amount))
    (ok true)
  )
)

;; Public Functions - Payments

(define-public (process-monthly-payment (volunteer principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (check-not-paused) err-contract-paused)
    (match (map-get? volunteers volunteer)
      volunteer-data
        (let
          (
            (tier (get compensation-tier volunteer-data))
            (payment-amount (unwrap! (map-get? compensation-tiers tier) err-invalid-tier))
            (blocks-since-last (- burn-block-height (get last-payment-block volunteer-data)))
            (payment-id (increment-payment-counter volunteer))
          )
          (asserts! (get is-active volunteer-data) err-volunteer-inactive)
          (asserts! (or (is-eq (get last-payment-block volunteer-data) u0) 
                       (>= blocks-since-last min-payment-interval)) 
                   err-payment-too-soon)
          (asserts! (>= (var-get treasury-balance) payment-amount) err-insufficient-balance)
          
          (try! (as-contract (stx-transfer? payment-amount tx-sender volunteer)))
          
          (map-set volunteers volunteer 
            (merge volunteer-data {
              total-received: (+ (get total-received volunteer-data) payment-amount),
              last-payment-block: burn-block-height,
              payment-count: (+ (get payment-count volunteer-data) u1)
            }))
          
          (map-set payment-history 
            {volunteer: volunteer, payment-id: payment-id}
            {
              amount: payment-amount,
              payment-type: "monthly-stipend",
              payment-block: burn-block-height,
              cycle: (var-get payment-cycle)
            })
          
          (var-set treasury-balance (- (var-get treasury-balance) payment-amount))
          (var-set total-disbursed (+ (var-get total-disbursed) payment-amount))
          (ok payment-amount)
        )
      err-not-found
    )
  )
)

(define-public (process-bonus-payment (volunteer principal) (amount uint) (description (string-ascii 50)))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (check-not-paused) err-contract-paused)
    (asserts! (> amount u0) err-invalid-amount)
    (match (map-get? volunteers volunteer)
      volunteer-data
        (let
          (
            (payment-id (increment-payment-counter volunteer))
          )
          (asserts! (get is-active volunteer-data) err-volunteer-inactive)
          (asserts! (>= (var-get treasury-balance) amount) err-insufficient-balance)
          
          (try! (as-contract (stx-transfer? amount tx-sender volunteer)))
          
          (map-set volunteers volunteer 
            (merge volunteer-data {
              total-received: (+ (get total-received volunteer-data) amount)
            }))
          
          (map-set payment-history 
            {volunteer: volunteer, payment-id: payment-id}
            {
              amount: amount,
              payment-type: description,
              payment-block: burn-block-height,
              cycle: (var-get payment-cycle)
            })
          
          (var-set treasury-balance (- (var-get treasury-balance) amount))
          (var-set total-disbursed (+ (var-get total-disbursed) amount))
          (ok true)
        )
      err-not-found
    )
  )
)

(define-public (advance-payment-cycle)
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (var-set payment-cycle (+ (var-get payment-cycle) u1))
    (ok (var-get payment-cycle))
  )
)

;; Public Functions - Reimbursements

(define-public (submit-reimbursement (amount uint) (description (string-ascii 256)))
  (begin
    (asserts! (check-not-paused) err-contract-paused)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-some (map-get? volunteers tx-sender)) err-not-found)
    (let
      (
        (reimbursement-id (var-get next-reimbursement-id))
      )
      (map-set reimbursements reimbursement-id {
        requester: tx-sender,
        amount: amount,
        description: description,
        status: "pending",
        request-block: burn-block-height,
        processed-block: u0,
        processor: none
      })
      (var-set next-reimbursement-id (+ reimbursement-id u1))
      (ok reimbursement-id)
    )
  )
)

(define-public (approve-reimbursement (reimbursement-id uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (check-not-paused) err-contract-paused)
    (match (map-get? reimbursements reimbursement-id)
      reimbursement-data
        (let
          (
            (amount (get amount reimbursement-data))
            (requester (get requester reimbursement-data))
            (payment-id (increment-payment-counter requester))
          )
          (asserts! (is-eq (get status reimbursement-data) "pending") err-invalid-status)
          (asserts! (>= (var-get treasury-balance) amount) err-insufficient-balance)
          
          (try! (as-contract (stx-transfer? amount tx-sender requester)))
          
          (map-set reimbursements reimbursement-id 
            (merge reimbursement-data {
              status: "approved-paid",
              processed-block: burn-block-height,
              processor: (some tx-sender)
            }))
          
          (match (map-get? volunteers requester)
            volunteer-data
              (map-set volunteers requester 
                (merge volunteer-data {
                  total-received: (+ (get total-received volunteer-data) amount)
                }))
            true
          )
          
          (map-set payment-history 
            {volunteer: requester, payment-id: payment-id}
            {
              amount: amount,
              payment-type: "reimbursement",
              payment-block: burn-block-height,
              cycle: (var-get payment-cycle)
            })
          
          (var-set treasury-balance (- (var-get treasury-balance) amount))
          (var-set total-disbursed (+ (var-get total-disbursed) amount))
          (ok true)
        )
      err-not-found
    )
  )
)

(define-public (reject-reimbursement (reimbursement-id uint) (reason (string-ascii 256)))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (check-not-paused) err-contract-paused)
    (match (map-get? reimbursements reimbursement-id)
      reimbursement-data
        (begin
          (asserts! (is-eq (get status reimbursement-data) "pending") err-invalid-status)
          (map-set reimbursements reimbursement-id 
            (merge reimbursement-data {
              status: "rejected",
              processed-block: burn-block-height,
              processor: (some tx-sender)
            }))
          (ok true)
        )
      err-not-found
    )
  )
)

;; title: volunteer-payroll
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

