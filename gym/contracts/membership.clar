;; Gym Membership Smart Contract
;; A comprehensive contract for managing gym memberships, payments, and access control

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-expired (err u103))
(define-constant err-insufficient-payment (err u104))
(define-constant err-invalid-duration (err u105))
(define-constant err-not-active (err u106))
(define-constant err-already-checked-in (err u107))

;; Data Variables
(define-data-var gym-name (string-ascii 50) "FitChain Gym")
(define-data-var monthly-fee uint u1000000) ;; 1 STX in micro-STX
(define-data-var total-members uint u0)
(define-data-var total-revenue uint u0)

;; Membership tiers
(define-map membership-tiers
    { tier-id: uint }
    {
        name: (string-ascii 30),
        price: uint,
        duration-days: uint,
        benefits: (string-ascii 100)
    }
)

;; Member data
(define-map members
    { member: principal }
    {
        tier-id: uint,
        start-date: uint,
        expiry-date: uint,
        is-active: bool,
        total-paid: uint,
        check-ins: uint
    }
)

;; Check-in records
(define-map daily-checkins
    { member: principal, date: uint }
    { checked-in: bool, timestamp: uint }
)

;; Trainer assignments
(define-map trainers
    { trainer: principal }
    { name: (string-ascii 50), is-active: bool, clients: uint }
)

;; Member-trainer relationships
(define-map member-trainers
    { member: principal }
    { trainer: principal, sessions-left: uint }
)

;; Initialize membership tiers
(map-set membership-tiers { tier-id: u1 }
    { name: "Basic", price: u1000000, duration-days: u30, benefits: "Gym access" })
(map-set membership-tiers { tier-id: u2 }
    { name: "Premium", price: u2500000, duration-days: u30, benefits: "Gym + Classes" })
(map-set membership-tiers { tier-id: u3 }
    { name: "VIP", price: u5000000, duration-days: u30, benefits: "All + Personal Trainer" })

;; Read-only functions
(define-read-only (get-gym-name)
    (ok (var-get gym-name))
)

(define-read-only (get-membership-tier (tier-id uint))
    (ok (map-get? membership-tiers { tier-id: tier-id }))
)

(define-read-only (get-member-info (member principal))
    (ok (map-get? members { member: member }))
)

(define-read-only (is-membership-active (member principal))
    (match (map-get? members { member: member })
        member-data (ok (and 
            (get is-active member-data)
            (>= (get expiry-date member-data) block-height)
        ))
        (ok false)
    )
)

(define-read-only (get-total-members)
    (ok (var-get total-members))
)

(define-read-only (get-total-revenue)
    (ok (var-get total-revenue))
)

(define-read-only (get-trainer-info (trainer principal))
    (ok (map-get? trainers { trainer: trainer }))
)

(define-read-only (get-member-trainer (member principal))
    (ok (map-get? member-trainers { member: member }))
)

(define-read-only (has-checked-in-today (member principal))
    (let ((today (/ block-height u144)))
        (ok (default-to false 
            (get checked-in (map-get? daily-checkins { member: member, date: today }))
        ))
    )
)

;; Public functions
(define-public (register-membership (tier-id uint))
    (let (
        (tier (unwrap! (map-get? membership-tiers { tier-id: tier-id }) err-not-found))
        (price (get price tier))
        (duration (get duration-days tier))
        (expiry (+ block-height (* duration u144)))
    )
        (asserts! (is-none (map-get? members { member: tx-sender })) err-already-exists)
        (try! (stx-transfer? price tx-sender contract-owner))
        
        (map-set members { member: tx-sender }
            {
                tier-id: tier-id,
                start-date: block-height,
                expiry-date: expiry,
                is-active: true,
                total-paid: price,
                check-ins: u0
            }
        )
        
        (var-set total-members (+ (var-get total-members) u1))
        (var-set total-revenue (+ (var-get total-revenue) price))
        (ok true)
    )
)

(define-public (renew-membership (tier-id uint))
    (let (
        (member-data (unwrap! (map-get? members { member: tx-sender }) err-not-found))
        (tier (unwrap! (map-get? membership-tiers { tier-id: tier-id }) err-not-found))
        (price (get price tier))
        (duration (get duration-days tier))
        (current-expiry (get expiry-date member-data))
        (new-expiry (+ (if (>= current-expiry block-height) current-expiry block-height) 
                      (* duration u144)))
    )
        (try! (stx-transfer? price tx-sender contract-owner))
        
        (map-set members { member: tx-sender }
            (merge member-data {
                tier-id: tier-id,
                expiry-date: new-expiry,
                is-active: true,
                total-paid: (+ (get total-paid member-data) price)
            })
        )
        
        (var-set total-revenue (+ (var-get total-revenue) price))
        (ok true)
    )
)

(define-public (check-in)
    (let (
        (member-data (unwrap! (map-get? members { member: tx-sender }) err-not-found))
        (today (/ block-height u144))
        (already-checked (default-to false 
            (get checked-in (map-get? daily-checkins { member: tx-sender, date: today }))))
    )
        (asserts! (get is-active member-data) err-not-active)
        (asserts! (>= (get expiry-date member-data) block-height) err-expired)
        (asserts! (not already-checked) err-already-checked-in)
        
        (map-set daily-checkins { member: tx-sender, date: today }
            { checked-in: true, timestamp: block-height }
        )
        
        (map-set members { member: tx-sender }
            (merge member-data { check-ins: (+ (get check-ins member-data) u1) })
        )
        (ok true)
    )
)

(define-public (cancel-membership)
    (let (
        (member-data (unwrap! (map-get? members { member: tx-sender }) err-not-found))
    )
        (asserts! (get is-active member-data) err-not-active)
        (map-set members { member: tx-sender }
            (merge member-data { is-active: false })
        )
        (ok true)
    )
)

(define-public (register-trainer (name (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? trainers { trainer: tx-sender })) err-already-exists)
        
        (map-set trainers { trainer: tx-sender }
            { name: name, is-active: true, clients: u0 }
        )
        (ok true)
    )
)

(define-public (assign-trainer (member principal) (trainer principal) (sessions uint))
    (let (
        (member-data (unwrap! (map-get? members { member: member }) err-not-found))
        (trainer-data (unwrap! (map-get? trainers { trainer: trainer }) err-not-found))
    )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (get is-active member-data) err-not-active)
        (asserts! (get is-active trainer-data) err-not-active)
        
        (map-set member-trainers { member: member }
            { trainer: trainer, sessions-left: sessions }
        )
        
        (map-set trainers { trainer: trainer }
            (merge trainer-data { clients: (+ (get clients trainer-data) u1) })
        )
        (ok true)
    )
)

(define-public (complete-training-session)
    (let (
        (assignment (unwrap! (map-get? member-trainers { member: tx-sender }) err-not-found))
        (sessions (get sessions-left assignment))
    )
        (asserts! (> sessions u0) err-not-found)
        
        (map-set member-trainers { member: tx-sender }
            (merge assignment { sessions-left: (- sessions u1) })
        )
        (ok true)
    )
)

;; Admin functions
(define-public (update-gym-name (new-name (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set gym-name new-name)
        (ok true)
    )
)

(define-public (add-membership-tier (tier-id uint) (name (string-ascii 30)) 
                                    (price uint) (duration uint) (benefits (string-ascii 100)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> duration u0) err-invalid-duration)
        
        (map-set membership-tiers { tier-id: tier-id }
            { name: name, price: price, duration-days: duration, benefits: benefits }
        )
        (ok true)
    )
)

(define-public (deactivate-trainer (trainer principal))
    (let (
        (trainer-data (unwrap! (map-get? trainers { trainer: trainer }) err-not-found))
    )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set trainers { trainer: trainer }
            (merge trainer-data { is-active: false })
        )
        (ok true)
    )
)

(define-public (withdraw-funds (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (try! (as-contract (stx-transfer? amount tx-sender recipient)))
        (ok true)
    )
)