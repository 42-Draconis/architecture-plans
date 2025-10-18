
;; title: architecture-plans
;; version: 1.0.0
;; summary: IP registry smart contract for architectural design ownership and building plan licensing
;; description: This contract manages the registration of architectural designs,
;;              tracks ownership, and handles licensing of building plans to third parties.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-license (err u104))
(define-constant err-license-expired (err u105))
(define-constant err-invalid-price (err u106))

;; data vars
;;
(define-data-var plan-id-nonce uint u0)
(define-data-var license-id-nonce uint u0)

;; data maps
;;

;; Map to store architectural plan details
(define-map architectural-plans
    { plan-id: uint }
    {
        owner: principal,
        title: (string-ascii 100),
        description: (string-utf8 500),
        ipfs-hash: (string-ascii 64),
        registration-date: uint,
        license-price: uint,
        is-active: bool
    }
)

;; Map to store licenses issued for plans
(define-map plan-licenses
    { license-id: uint }
    {
        plan-id: uint,
        licensee: principal,
        licensor: principal,
        issue-date: uint,
        expiry-date: uint,
        license-fee: uint,
        is-active: bool
    }
)

;; Map to track plans owned by each address
(define-map owner-plans
    { owner: principal, plan-id: uint }
    { registered: bool }
)

;; Map to track licenses held by each address
(define-map licensee-plans
    { licensee: principal, license-id: uint }
    { held: bool }
)

;; public functions
;;

;; Register a new architectural plan
(define-public (register-plan (title (string-ascii 100))
                               (description (string-utf8 500))
                               (ipfs-hash (string-ascii 64))
                               (license-price uint))
    (let
        (
            (new-plan-id (+ (var-get plan-id-nonce) u1))
        )
        ;; Validate license price
        (asserts! (> license-price u0) err-invalid-price)

        ;; Store plan details
        (map-set architectural-plans
            { plan-id: new-plan-id }
            {
                owner: tx-sender,
                title: title,
                description: description,
                ipfs-hash: ipfs-hash,
                registration-date: block-height,
                license-price: license-price,
                is-active: true
            }
        )

        ;; Track ownership
        (map-set owner-plans
            { owner: tx-sender, plan-id: new-plan-id }
            { registered: true }
        )

        ;; Increment nonce
        (var-set plan-id-nonce new-plan-id)

        (ok new-plan-id)
    )
)

;; Update plan details (only by owner)
(define-public (update-plan (plan-id uint)
                            (title (string-ascii 100))
                            (description (string-utf8 500))
                            (license-price uint))
    (let
        (
            (plan (unwrap! (map-get? architectural-plans { plan-id: plan-id }) err-not-found))
        )
        ;; Verify ownership
        (asserts! (is-eq tx-sender (get owner plan)) err-unauthorized)

        ;; Validate license price
        (asserts! (> license-price u0) err-invalid-price)

        ;; Update plan
        (map-set architectural-plans
            { plan-id: plan-id }
            (merge plan {
                title: title,
                description: description,
                license-price: license-price
            })
        )

        (ok true)
    )
)

;; Deactivate a plan (only by owner)
(define-public (deactivate-plan (plan-id uint))
    (let
        (
            (plan (unwrap! (map-get? architectural-plans { plan-id: plan-id }) err-not-found))
        )
        ;; Verify ownership
        (asserts! (is-eq tx-sender (get owner plan)) err-unauthorized)

        ;; Deactivate plan
        (map-set architectural-plans
            { plan-id: plan-id }
            (merge plan { is-active: false })
        )

        (ok true)
    )
)

;; Reactivate a plan (only by owner)
(define-public (reactivate-plan (plan-id uint))
    (let
        (
            (plan (unwrap! (map-get? architectural-plans { plan-id: plan-id }) err-not-found))
        )
        ;; Verify ownership
        (asserts! (is-eq tx-sender (get owner plan)) err-unauthorized)

        ;; Reactivate plan
        (map-set architectural-plans
            { plan-id: plan-id }
            (merge plan { is-active: true })
        )

        (ok true)
    )
)

;; Purchase a license for a plan
(define-public (purchase-license (plan-id uint) (duration uint))
    (let
        (
            (plan (unwrap! (map-get? architectural-plans { plan-id: plan-id }) err-not-found))
            (new-license-id (+ (var-get license-id-nonce) u1))
            (license-fee (get license-price plan))
        )
        ;; Verify plan is active
        (asserts! (get is-active plan) err-invalid-license)

        ;; Transfer payment to plan owner
        (try! (stx-transfer? license-fee tx-sender (get owner plan)))

        ;; Create license
        (map-set plan-licenses
            { license-id: new-license-id }
            {
                plan-id: plan-id,
                licensee: tx-sender,
                licensor: (get owner plan),
                issue-date: block-height,
                expiry-date: (+ block-height duration),
                license-fee: license-fee,
                is-active: true
            }
        )

        ;; Track licensee
        (map-set licensee-plans
            { licensee: tx-sender, license-id: new-license-id }
            { held: true }
        )

        ;; Increment nonce
        (var-set license-id-nonce new-license-id)

        (ok new-license-id)
    )
)

;; Revoke a license (only by licensor)
(define-public (revoke-license (license-id uint))
    (let
        (
            (license (unwrap! (map-get? plan-licenses { license-id: license-id }) err-not-found))
        )
        ;; Verify caller is the licensor
        (asserts! (is-eq tx-sender (get licensor license)) err-unauthorized)

        ;; Deactivate license
        (map-set plan-licenses
            { license-id: license-id }
            (merge license { is-active: false })
        )

        (ok true)
    )
)

;; Transfer plan ownership
(define-public (transfer-plan (plan-id uint) (new-owner principal))
    (let
        (
            (plan (unwrap! (map-get? architectural-plans { plan-id: plan-id }) err-not-found))
        )
        ;; Verify ownership
        (asserts! (is-eq tx-sender (get owner plan)) err-unauthorized)

        ;; Remove from old owner's tracking
        (map-delete owner-plans { owner: tx-sender, plan-id: plan-id })

        ;; Add to new owner's tracking
        (map-set owner-plans
            { owner: new-owner, plan-id: plan-id }
            { registered: true }
        )

        ;; Update plan ownership
        (map-set architectural-plans
            { plan-id: plan-id }
            (merge plan { owner: new-owner })
        )

        (ok true)
    )
)

;; read only functions
;;

;; Get plan details
(define-read-only (get-plan (plan-id uint))
    (ok (map-get? architectural-plans { plan-id: plan-id }))
)

;; Get license details
(define-read-only (get-license (license-id uint))
    (ok (map-get? plan-licenses { license-id: license-id }))
)

;; Check if an address owns a specific plan
(define-read-only (is-plan-owner (owner principal) (plan-id uint))
    (default-to false (get registered (map-get? owner-plans { owner: owner, plan-id: plan-id })))
)

;; Check if an address holds a specific license
(define-read-only (has-license (licensee principal) (license-id uint))
    (default-to false (get held (map-get? licensee-plans { licensee: licensee, license-id: license-id })))
)

;; Verify if a license is valid (active and not expired)
(define-read-only (is-license-valid (license-id uint))
    (match (map-get? plan-licenses { license-id: license-id })
        license (ok (and
                    (get is-active license)
                    (< block-height (get expiry-date license))))
        err-not-found
    )
)

;; Get current plan ID nonce
(define-read-only (get-plan-id-nonce)
    (ok (var-get plan-id-nonce))
)

;; Get current license ID nonce
(define-read-only (get-license-id-nonce)
    (ok (var-get license-id-nonce))
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (ok contract-owner)
)

;; private functions
;;

