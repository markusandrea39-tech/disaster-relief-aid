;; Disaster Relief Aid Distribution Smart Contract
;; Manages transparent and automated disbursement of emergency aid to verified disaster victims

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-already-verified (err u106))
(define-constant err-not-verified (err u107))
(define-constant err-already-received (err u108))
(define-constant err-disaster-inactive (err u109))
(define-constant err-invalid-status (err u110))

;; Data Variables
(define-data-var disaster-counter uint u0)
(define-data-var victim-counter uint u0)
(define-data-var verifier-counter uint u0)
(define-data-var donation-counter uint u0)
(define-data-var total-funds-collected uint u0)
(define-data-var total-funds-distributed uint u0)

;; Data Maps

;; Disaster Events Storage
(define-map disasters
  { disaster-id: uint }
  {
    name: (string-ascii 100),
    location: (string-ascii 100),
    disaster-type: (string-ascii 50),
    severity-level: uint,
    start-date: uint,
    status: (string-ascii 20),
    total-allocated-funds: uint,
    total-distributed-funds: uint,
    verified-victims-count: uint,
    created-by: principal,
    created-at: uint
  }
)

;; Victim Records
(define-map victims
  { victim-id: uint }
  {
    disaster-id: uint,
    victim-address: principal,
    full-name: (string-ascii 100),
    national-id: (string-ascii 50),
    location: (string-ascii 100),
    family-size: uint,
    verified: bool,
    verified-by: (optional principal),
    verified-at: (optional uint),
    aid-amount: uint,
    aid-received: bool,
    registered-at: uint
  }
)

;; Verifier Registry
(define-map verifiers
  { verifier-address: principal }
  {
    verifier-id: uint,
    full-name: (string-ascii 100),
    organization: (string-ascii 100),
    authorized: bool,
    total-verifications: uint,
    registered-at: uint
  }
)

;; Donation Records
(define-map donations
  { donation-id: uint }
  {
    donor: principal,
    amount: uint,
    disaster-id: uint,
    donated-at: uint,
    message: (string-ascii 200)
  }
)

;; Lookup Maps
(define-map disaster-victim-lookup
  { disaster-id: uint, victim-address: principal }
  { victim-id: uint }
)

(define-map victim-national-id-lookup
  { disaster-id: uint, national-id: (string-ascii 50) }
  { victim-id: uint }
)

;; Administrative Functions

;; Register a new disaster event
(define-public (register-disaster
  (name (string-ascii 100))
  (location (string-ascii 100))
  (disaster-type (string-ascii 50))
  (severity-level uint)
  (start-date uint))
  (let
    (
      (new-disaster-id (+ (var-get disaster-counter) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= severity-level u1) (<= severity-level u10)) err-invalid-amount)
    
    (map-set disasters
      { disaster-id: new-disaster-id }
      {
        name: name,
        location: location,
        disaster-type: disaster-type,
        severity-level: severity-level,
        start-date: start-date,
        status: "active",
        total-allocated-funds: u0,
        total-distributed-funds: u0,
        verified-victims-count: u0,
        created-by: tx-sender,
        created-at: stacks-block-height
      }
    )
    
    (var-set disaster-counter new-disaster-id)
    (ok new-disaster-id)
  )
)

;; Authorize a verifier
(define-public (authorize-verifier
  (verifier-address principal)
  (full-name (string-ascii 100))
  (organization (string-ascii 100)))
  (let
    (
      (new-verifier-id (+ (var-get verifier-counter) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? verifiers { verifier-address: verifier-address })) err-already-exists)
    
    (map-set verifiers
      { verifier-address: verifier-address }
      {
        verifier-id: new-verifier-id,
        full-name: full-name,
        organization: organization,
        authorized: true,
        total-verifications: u0,
        registered-at: stacks-block-height
      }
    )
    
    (var-set verifier-counter new-verifier-id)
    (ok new-verifier-id)
  )
)

;; Update disaster status
(define-public (update-disaster-status (disaster-id uint) (new-status (string-ascii 20)))
  (let
    (
      (disaster (unwrap! (map-get? disasters { disaster-id: disaster-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set disasters
      { disaster-id: disaster-id }
      (merge disaster { status: new-status })
    )
    (ok true)
  )
)

;; Victim Registration and Verification Functions

;; Register a victim for aid
(define-public (register-victim
  (disaster-id uint)
  (victim-address principal)
  (full-name (string-ascii 100))
  (national-id (string-ascii 50))
  (location (string-ascii 100))
  (family-size uint))
  (let
    (
      (disaster (unwrap! (map-get? disasters { disaster-id: disaster-id }) err-not-found))
      (new-victim-id (+ (var-get victim-counter) u1))
    )
    (asserts! (is-eq (get status disaster) "active") err-disaster-inactive)
    (asserts!
      (is-none (map-get? disaster-victim-lookup { disaster-id: disaster-id, victim-address: victim-address }))
      err-already-exists
    )
    (asserts!
      (is-none (map-get? victim-national-id-lookup { disaster-id: disaster-id, national-id: national-id }))
      err-already-exists
    )
    (asserts! (> family-size u0) err-invalid-amount)
    
    (map-set victims
      { victim-id: new-victim-id }
      {
        disaster-id: disaster-id,
        victim-address: victim-address,
        full-name: full-name,
        national-id: national-id,
        location: location,
        family-size: family-size,
        verified: false,
        verified-by: none,
        verified-at: none,
        aid-amount: u0,
        aid-received: false,
        registered-at: stacks-block-height
      }
    )
    
    (map-set disaster-victim-lookup
      { disaster-id: disaster-id, victim-address: victim-address }
      { victim-id: new-victim-id }
    )
    
    (map-set victim-national-id-lookup
      { disaster-id: disaster-id, national-id: national-id }
      { victim-id: new-victim-id }
    )
    
    (var-set victim-counter new-victim-id)
    (ok new-victim-id)
  )
)

;; Verify a victim's eligibility for aid
(define-public (verify-victim (victim-id uint) (aid-amount uint))
  (let
    (
      (victim (unwrap! (map-get? victims { victim-id: victim-id }) err-not-found))
      (verifier (unwrap! (map-get? verifiers { verifier-address: tx-sender }) err-unauthorized))
      (disaster (unwrap! (map-get? disasters { disaster-id: (get disaster-id victim) }) err-not-found))
    )
    (asserts! (get authorized verifier) err-unauthorized)
    (asserts! (not (get verified victim)) err-already-verified)
    (asserts! (> aid-amount u0) err-invalid-amount)
    
    (map-set victims
      { victim-id: victim-id }
      (merge victim {
        verified: true,
        verified-by: (some tx-sender),
        verified-at: (some stacks-block-height),
        aid-amount: aid-amount
      })
    )
    
    (map-set verifiers
      { verifier-address: tx-sender }
      (merge verifier { total-verifications: (+ (get total-verifications verifier) u1) })
    )
    
    (map-set disasters
      { disaster-id: (get disaster-id victim) }
      (merge disaster { verified-victims-count: (+ (get verified-victims-count disaster) u1) })
    )
    
    (ok true)
  )
)

;; Funding Functions

;; Donate funds to a disaster relief effort
(define-public (donate-to-disaster
  (disaster-id uint)
  (amount uint)
  (message (string-ascii 200)))
  (let
    (
      (disaster (unwrap! (map-get? disasters { disaster-id: disaster-id }) err-not-found))
      (new-donation-id (+ (var-get donation-counter) u1))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-eq (get status disaster) "active") err-disaster-inactive)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set donations
      { donation-id: new-donation-id }
      {
        donor: tx-sender,
        amount: amount,
        disaster-id: disaster-id,
        donated-at: stacks-block-height,
        message: message
      }
    )
    
    (map-set disasters
      { disaster-id: disaster-id }
      (merge disaster {
        total-allocated-funds: (+ (get total-allocated-funds disaster) amount)
      })
    )
    
    (var-set donation-counter new-donation-id)
    (var-set total-funds-collected (+ (var-get total-funds-collected) amount))
    (ok new-donation-id)
  )
)

;; Distribution Functions

;; Distribute aid to a verified victim
(define-public (distribute-aid (victim-id uint))
  (let
    (
      (victim (unwrap! (map-get? victims { victim-id: victim-id }) err-not-found))
      (disaster (unwrap! (map-get? disasters { disaster-id: (get disaster-id victim) }) err-not-found))
      (aid-amount (get aid-amount victim))
    )
    (asserts! (get verified victim) err-not-verified)
    (asserts! (not (get aid-received victim)) err-already-received)
    (asserts! (> aid-amount u0) err-invalid-amount)
    (asserts!
      (>= (get total-allocated-funds disaster) (+ (get total-distributed-funds disaster) aid-amount))
      err-insufficient-funds
    )
    
    (try! (as-contract (stx-transfer? aid-amount tx-sender (get victim-address victim))))
    
    (map-set victims
      { victim-id: victim-id }
      (merge victim { aid-received: true })
    )
    
    (map-set disasters
      { disaster-id: (get disaster-id victim) }
      (merge disaster {
        total-distributed-funds: (+ (get total-distributed-funds disaster) aid-amount)
      })
    )
    
    (var-set total-funds-distributed (+ (var-get total-funds-distributed) aid-amount))
    (ok true)
  )
)

;; Batch distribute aid to multiple verified victims
(define-public (batch-distribute-aid (victim-ids (list 20 uint)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map distribute-aid-internal victim-ids))
  )
)

(define-private (distribute-aid-internal (victim-id uint))
  (match (distribute-aid victim-id)
    success true
    error false
  )
)

;; Read-only Functions

;; Get disaster information
(define-read-only (get-disaster (disaster-id uint))
  (map-get? disasters { disaster-id: disaster-id })
)

;; Get victim information
(define-read-only (get-victim (victim-id uint))
  (map-get? victims { victim-id: victim-id })
)

;; Get verifier information
(define-read-only (get-verifier (verifier-address principal))
  (map-get? verifiers { verifier-address: verifier-address })
)

;; Get donation information
(define-read-only (get-donation (donation-id uint))
  (map-get? donations { donation-id: donation-id })
)

;; Get victim by disaster and address
(define-read-only (get-victim-by-disaster-and-address (disaster-id uint) (victim-address principal))
  (match (map-get? disaster-victim-lookup { disaster-id: disaster-id, victim-address: victim-address })
    lookup-result (map-get? victims { victim-id: (get victim-id lookup-result) })
    none
  )
)

;; Get victim by disaster and national ID
(define-read-only (get-victim-by-national-id (disaster-id uint) (national-id (string-ascii 50)))
  (match (map-get? victim-national-id-lookup { disaster-id: disaster-id, national-id: national-id })
    lookup-result (map-get? victims { victim-id: (get victim-id lookup-result) })
    none
  )
)

;; Check if address is authorized verifier
(define-read-only (is-authorized-verifier (verifier-address principal))
  (match (map-get? verifiers { verifier-address: verifier-address })
    verifier-data (get authorized verifier-data)
    false
  )
)

;; Get total disasters registered
(define-read-only (get-total-disasters)
  (ok (var-get disaster-counter))
)

;; Get total victims registered
(define-read-only (get-total-victims)
  (ok (var-get victim-counter))
)

;; Get total verifiers
(define-read-only (get-total-verifiers)
  (ok (var-get verifier-counter))
)

;; Get total donations
(define-read-only (get-total-donations)
  (ok (var-get donation-counter))
)

;; Get total funds collected
(define-read-only (get-total-funds-collected)
  (ok (var-get total-funds-collected))
)

;; Get total funds distributed
(define-read-only (get-total-funds-distributed)
  (ok (var-get total-funds-distributed))
)

;; Get available funds for distribution
(define-read-only (get-available-funds)
  (ok (- (var-get total-funds-collected) (var-get total-funds-distributed)))
)

;; Get disaster statistics
(define-read-only (get-disaster-statistics (disaster-id uint))
  (match (map-get? disasters { disaster-id: disaster-id })
    disaster-data (ok {
      total-allocated: (get total-allocated-funds disaster-data),
      total-distributed: (get total-distributed-funds disaster-data),
      remaining-funds: (- (get total-allocated-funds disaster-data) (get total-distributed-funds disaster-data)),
      verified-victims: (get verified-victims-count disaster-data),
      status: (get status disaster-data)
    })
    err-not-found
  )
)

;; Calculate recommended aid amount based on family size
(define-read-only (calculate-recommended-aid (family-size uint) (base-amount uint))
  (ok (* base-amount (+ u1 (/ family-size u2))))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; Check if disaster is active
(define-read-only (is-disaster-active (disaster-id uint))
  (match (map-get? disasters { disaster-id: disaster-id })
    disaster-data (ok (is-eq (get status disaster-data) "active"))
    err-not-found
  )
)

;; Get victim aid status
(define-read-only (get-victim-aid-status (victim-id uint))
  (match (map-get? victims { victim-id: victim-id })
    victim-data (ok {
      verified: (get verified victim-data),
      aid-amount: (get aid-amount victim-data),
      aid-received: (get aid-received victim-data),
      can-receive-aid: (and (get verified victim-data) (not (get aid-received victim-data)))
    })
    err-not-found
  )
)

;; title: relief-distribution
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

