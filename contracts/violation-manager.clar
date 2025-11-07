;; Parking Violation Management System
;; A comprehensive contract for managing parking citations, payments, appeals, and vehicle boots

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-paid (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-already-appealed (err u105))
(define-constant err-invalid-status (err u106))
(define-constant err-already-booted (err u107))
(define-constant err-not-booted (err u108))
(define-constant err-insufficient-payment (err u109))

;; Data Variables
(define-data-var citation-nonce uint u0)
(define-data-var appeal-nonce uint u0)
(define-data-var boot-nonce uint u0)
(define-data-var payment-nonce uint u0)

;; Citation status types
(define-constant status-active "active")
(define-constant status-paid "paid")
(define-constant status-appealed "appealed")
(define-constant status-dismissed "dismissed")
(define-constant status-overdue "overdue")

;; Appeal status types
(define-constant appeal-pending "pending")
(define-constant appeal-approved "approved")
(define-constant appeal-denied "denied")

;; Data Maps

;; Citation records
(define-map citations
    { citation-id: uint }
    {
        license-plate: (string-ascii 20),
        officer: principal,
        offense-description: (string-utf8 256),
        fine-amount: uint,
        amount-paid: uint,
        location: (string-utf8 128),
        issue-date: uint,
        status: (string-ascii 20),
        due-date: uint
    }
)

;; Payment records
(define-map payments
    { payment-id: uint }
    {
        citation-id: uint,
        payer: principal,
        amount: uint,
        payment-method: (string-ascii 50),
        payment-date: uint,
        transaction-reference: (string-ascii 100)
    }
)

;; Appeal records
(define-map appeals
    { appeal-id: uint }
    {
        citation-id: uint,
        appellant: principal,
        reason: (string-utf8 512),
        evidence-url: (string-utf8 256),
        submission-date: uint,
        review-date: (optional uint),
        reviewer: (optional principal),
        status: (string-ascii 20),
        decision-notes: (optional (string-utf8 512))
    }
)

;; Boot records
(define-map boots
    { boot-id: uint }
    {
        license-plate: (string-ascii 20),
        citation-ids: (list 10 uint),
        boot-date: uint,
        removal-date: (optional uint),
        officer: principal,
        location: (string-utf8 128),
        is-active: bool
    }
)

;; Vehicle violation history
(define-map vehicle-history
    { license-plate: (string-ascii 20) }
    {
        total-citations: uint,
        total-fines: uint,
        total-paid: uint,
        outstanding-balance: uint,
        active-citations: (list 20 uint),
        is-booted: bool
    }
)

;; Citation to appeal mapping
(define-map citation-appeals
    { citation-id: uint }
    { appeal-id: uint }
)

;; Authorization maps
(define-map enforcement-officers principal bool)
(define-map payment-processors principal bool)
(define-map appeals-officers principal bool)

;; Authorization functions
(define-public (add-enforcement-officer (officer principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set enforcement-officers officer true))
    )
)

(define-public (add-payment-processor (processor principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set payment-processors processor true))
    )
)

(define-public (add-appeals-officer (officer principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set appeals-officers officer true))
    )
)

;; Helper functions
(define-private (is-enforcement-officer (officer principal))
    (default-to false (map-get? enforcement-officers officer))
)

(define-private (is-payment-processor (processor principal))
    (default-to false (map-get? payment-processors processor))
)

(define-private (is-appeals-officer (officer principal))
    (default-to false (map-get? appeals-officers officer))
)

;; Core citation functions
(define-public (issue-citation 
    (license-plate (string-ascii 20))
    (offense-description (string-utf8 256))
    (fine-amount uint)
    (location (string-utf8 128))
    (due-date uint))
    (let
        (
            (citation-id (+ (var-get citation-nonce) u1))
            (current-time stacks-block-height)
        )
        (asserts! (or (is-enforcement-officer tx-sender) (is-eq tx-sender contract-owner)) err-unauthorized)
        (asserts! (> fine-amount u0) err-invalid-amount)
        
        (map-set citations
            { citation-id: citation-id }
            {
                license-plate: license-plate,
                officer: tx-sender,
                offense-description: offense-description,
                fine-amount: fine-amount,
                amount-paid: u0,
                location: location,
                issue-date: current-time,
                status: status-active,
                due-date: due-date
            }
        )
        
        (var-set citation-nonce citation-id)
        (update-vehicle-history license-plate citation-id fine-amount)
        (ok citation-id)
    )
)

;; Update vehicle history
(define-private (update-vehicle-history (license-plate (string-ascii 20)) (citation-id uint) (fine-amount uint))
    (let
        (
            (history (default-to 
                {
                    total-citations: u0,
                    total-fines: u0,
                    total-paid: u0,
                    outstanding-balance: u0,
                    active-citations: (list ),
                    is-booted: false
                }
                (map-get? vehicle-history { license-plate: license-plate })
            ))
        )
        (map-set vehicle-history
            { license-plate: license-plate }
            {
                total-citations: (+ (get total-citations history) u1),
                total-fines: (+ (get total-fines history) fine-amount),
                total-paid: (get total-paid history),
                outstanding-balance: (+ (get outstanding-balance history) fine-amount),
                active-citations: (unwrap-panic (as-max-len? (append (get active-citations history) citation-id) u20)),
                is-booted: (get is-booted history)
            }
        )
    )
)

;; Process payment
(define-public (process-payment 
    (citation-id uint)
    (amount uint)
    (payment-method (string-ascii 50))
    (transaction-reference (string-ascii 100)))
    (let
        (
            (citation (unwrap! (map-get? citations { citation-id: citation-id }) err-not-found))
            (payment-id (+ (var-get payment-nonce) u1))
            (remaining-balance (- (get fine-amount citation) (get amount-paid citation)))
        )
        (asserts! (or (is-payment-processor tx-sender) (is-eq tx-sender contract-owner)) err-unauthorized)
        (asserts! (not (is-eq (get status citation) status-paid)) err-already-paid)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (<= amount remaining-balance) err-invalid-amount)
        
        (map-set payments
            { payment-id: payment-id }
            {
                citation-id: citation-id,
                payer: tx-sender,
                amount: amount,
                payment-method: payment-method,
                payment-date: stacks-block-height,
                transaction-reference: transaction-reference
            }
        )
        
        (let
            (
                (new-amount-paid (+ (get amount-paid citation) amount))
                (new-status (if (is-eq new-amount-paid (get fine-amount citation)) status-paid status-active))
            )
            (map-set citations
                { citation-id: citation-id }
                (merge citation { 
                    amount-paid: new-amount-paid,
                    status: new-status
                })
            )
            
            (update-payment-history (get license-plate citation) amount)
        )
        
        (var-set payment-nonce payment-id)
        (ok payment-id)
    )
)

;; Update payment history
(define-private (update-payment-history (license-plate (string-ascii 20)) (amount uint))
    (let
        (
            (history (unwrap-panic (map-get? vehicle-history { license-plate: license-plate })))
        )
        (map-set vehicle-history
            { license-plate: license-plate }
            (merge history {
                total-paid: (+ (get total-paid history) amount),
                outstanding-balance: (- (get outstanding-balance history) amount)
            })
        )
    )
)

;; Submit appeal
(define-public (submit-appeal
    (citation-id uint)
    (reason (string-utf8 512))
    (evidence-url (string-utf8 256)))
    (let
        (
            (citation (unwrap! (map-get? citations { citation-id: citation-id }) err-not-found))
            (appeal-id (+ (var-get appeal-nonce) u1))
        )
        (asserts! (not (is-some (map-get? citation-appeals { citation-id: citation-id }))) err-already-appealed)
        (asserts! (not (is-eq (get status citation) status-paid)) err-invalid-status)
        
        (map-set appeals
            { appeal-id: appeal-id }
            {
                citation-id: citation-id,
                appellant: tx-sender,
                reason: reason,
                evidence-url: evidence-url,
                submission-date: stacks-block-height,
                review-date: none,
                reviewer: none,
                status: appeal-pending,
                decision-notes: none
            }
        )
        
        (map-set citation-appeals { citation-id: citation-id } { appeal-id: appeal-id })
        
        (map-set citations
            { citation-id: citation-id }
            (merge citation { status: status-appealed })
        )
        
        (var-set appeal-nonce appeal-id)
        (ok appeal-id)
    )
)

;; Review appeal
(define-public (review-appeal
    (appeal-id uint)
    (approved bool)
    (decision-notes (string-utf8 512)))
    (let
        (
            (appeal (unwrap! (map-get? appeals { appeal-id: appeal-id }) err-not-found))
            (citation (unwrap! (map-get? citations { citation-id: (get citation-id appeal) }) err-not-found))
        )
        (asserts! (or (is-appeals-officer tx-sender) (is-eq tx-sender contract-owner)) err-unauthorized)
        (asserts! (is-eq (get status appeal) appeal-pending) err-invalid-status)
        
        (map-set appeals
            { appeal-id: appeal-id }
            (merge appeal {
                review-date: (some stacks-block-height),
                reviewer: (some tx-sender),
                status: (if approved appeal-approved appeal-denied),
                decision-notes: (some decision-notes)
            })
        )
        
        (map-set citations
            { citation-id: (get citation-id appeal) }
            (merge citation {
                status: (if approved status-dismissed status-active)
            })
        )
        
        (ok true)
    )
)

;; Place boot on vehicle
(define-public (place-boot
    (license-plate (string-ascii 20))
    (citation-ids (list 10 uint))
    (location (string-utf8 128)))
    (let
        (
            (boot-id (+ (var-get boot-nonce) u1))
            (history (unwrap! (map-get? vehicle-history { license-plate: license-plate }) err-not-found))
        )
        (asserts! (or (is-enforcement-officer tx-sender) (is-eq tx-sender contract-owner)) err-unauthorized)
        (asserts! (not (get is-booted history)) err-already-booted)
        
        (map-set boots
            { boot-id: boot-id }
            {
                license-plate: license-plate,
                citation-ids: citation-ids,
                boot-date: stacks-block-height,
                removal-date: none,
                officer: tx-sender,
                location: location,
                is-active: true
            }
        )
        
        (map-set vehicle-history
            { license-plate: license-plate }
            (merge history { is-booted: true })
        )
        
        (var-set boot-nonce boot-id)
        (ok boot-id)
    )
)

;; Remove boot from vehicle
(define-public (remove-boot (boot-id uint))
    (let
        (
            (boot (unwrap! (map-get? boots { boot-id: boot-id }) err-not-found))
            (history (unwrap! (map-get? vehicle-history { license-plate: (get license-plate boot) }) err-not-found))
        )
        (asserts! (or (is-enforcement-officer tx-sender) (is-eq tx-sender contract-owner)) err-unauthorized)
        (asserts! (get is-active boot) err-not-booted)
        
        (map-set boots
            { boot-id: boot-id }
            (merge boot {
                removal-date: (some stacks-block-height),
                is-active: false
            })
        )
        
        (map-set vehicle-history
            { license-plate: (get license-plate boot) }
            (merge history { is-booted: false })
        )
        
        (ok true)
    )
)

;; Read-only functions

(define-read-only (get-citation (citation-id uint))
    (ok (map-get? citations { citation-id: citation-id }))
)

(define-read-only (get-payment (payment-id uint))
    (ok (map-get? payments { payment-id: payment-id }))
)

(define-read-only (get-appeal (appeal-id uint))
    (ok (map-get? appeals { appeal-id: appeal-id }))
)

(define-read-only (get-boot (boot-id uint))
    (ok (map-get? boots { boot-id: boot-id }))
)

(define-read-only (get-vehicle-history (license-plate (string-ascii 20)))
    (ok (map-get? vehicle-history { license-plate: license-plate }))
)

(define-read-only (get-citation-appeal (citation-id uint))
    (ok (map-get? citation-appeals { citation-id: citation-id }))
)

