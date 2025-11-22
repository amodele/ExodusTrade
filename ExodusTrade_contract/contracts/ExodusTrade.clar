;; title: ExodusTrade
;; version: 1.0.0
;; summary: Climate migration protocol tracking climate-driven displacement
;; description: This contract tracks climate-driven displacement, population flows,
;;              and geopolitical shifts through on-chain synthetic derivatives.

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
(define-constant err-invalid-amount (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-price (err u105))
(define-constant err-insufficient-balance (err u106))
(define-constant err-expired (err u107))
(define-constant err-invalid-parameters (err u108))

;; data vars
;;
(define-data-var contract-paused bool false)
(define-data-var region-counter uint u0)
(define-data-var derivative-counter uint u0)
(define-data-var migration-event-counter uint u0)

;; data maps
;;

;; Climate migration regions with displacement tracking
(define-map regions
    { region-id: uint }
    {
        name: (string-ascii 50),
        displacement-index: uint,  ;; Current displacement severity (0-100)
        population-flow: int,      ;; Net migration (+outflow, -inflow)
        geopolitical-risk: uint,   ;; Risk score (0-100)
        last-updated: uint,
        is-active: bool
    }
)

;; Synthetic derivatives for migration exposure
(define-map derivatives
    { derivative-id: uint }
    {
        region-id: uint,
        derivative-type: (string-ascii 20),  ;; "displacement", "flow", "risk"
        strike-value: uint,                   ;; Target value for settlement
        current-value: uint,                  ;; Current market value
        expiration: uint,                     ;; Block height for expiration
        collateral: uint,                     ;; Collateral locked
        creator: principal,
        is-settled: bool
    }
)

;; User positions in derivatives
(define-map positions
    { user: principal, derivative-id: uint }
    {
        position-type: (string-ascii 10),  ;; "long" or "short"
        amount: uint,
        entry-price: uint,
        collateral: uint
    }
)

;; Migration events tracking
(define-map migration-events
    { event-id: uint }
    {
        region-id: uint,
        event-type: (string-ascii 30),  ;; "displacement", "climate-event", "conflict"
        severity: uint,                  ;; Severity (0-100)
        affected-population: uint,
        timestamp: uint,
        reporter: principal,
        verified: bool
    }
)

;; Oracle authorization for data updates
(define-map authorized-oracles
    { oracle: principal }
    { is-authorized: bool }
)

;; User balances for derivative trading
(define-map user-balances
    { user: principal }
    { balance: uint }
)

;; public functions
;;

;; Admin: Create a new climate migration region
(define-public (create-region (name (string-ascii 50)) (initial-displacement uint) (initial-risk uint))
    (let
        (
            (new-region-id (+ (var-get region-counter) u1))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (and (<= initial-displacement u100) (<= initial-risk u100)) err-invalid-parameters)

        (map-set regions
            { region-id: new-region-id }
            {
                name: name,
                displacement-index: initial-displacement,
                population-flow: 0,
                geopolitical-risk: initial-risk,
                last-updated: stacks-block-height,
                is-active: true
            }
        )
        (var-set region-counter new-region-id)
        (ok new-region-id)
    )
)

;; Create a synthetic derivative for migration exposure
(define-public (create-derivative
    (region-id uint)
    (derivative-type (string-ascii 20))
    (strike-value uint)
    (expiration uint)
    (collateral-amount uint))
    (let
        (
            (new-derivative-id (+ (var-get derivative-counter) u1))
            (region-data (unwrap! (map-get? regions { region-id: region-id }) err-not-found))
            (user-balance (default-to { balance: u0 } (map-get? user-balances { user: tx-sender })))
        )
        (asserts! (>= (get balance user-balance) collateral-amount) err-insufficient-balance)
        (asserts! (> expiration stacks-block-height) err-invalid-parameters)
        (asserts! (> collateral-amount u0) err-invalid-amount)
        (asserts! (get is-active region-data) err-invalid-parameters)

        ;; Deduct collateral from user balance
        (map-set user-balances
            { user: tx-sender }
            { balance: (- (get balance user-balance) collateral-amount) }
        )

        (map-set derivatives
            { derivative-id: new-derivative-id }
            {
                region-id: region-id,
                derivative-type: derivative-type,
                strike-value: strike-value,
                current-value: strike-value,
                expiration: expiration,
                collateral: collateral-amount,
                creator: tx-sender,
                is-settled: false
            }
        )
        (var-set derivative-counter new-derivative-id)
        (ok new-derivative-id)
    )
)

;; Take a position in a derivative (long or short)
(define-public (open-position
    (derivative-id uint)
    (position-type (string-ascii 10))
    (amount uint)
    (collateral-amount uint))
    (let
        (
            (derivative (unwrap! (map-get? derivatives { derivative-id: derivative-id }) err-not-found))
            (user-balance (default-to { balance: u0 } (map-get? user-balances { user: tx-sender })))
        )
        (asserts! (>= (get balance user-balance) collateral-amount) err-insufficient-balance)
        (asserts! (not (get is-settled derivative)) err-expired)
        (asserts! (< stacks-block-height (get expiration derivative)) err-expired)
        (asserts! (> amount u0) err-invalid-amount)

        ;; Deduct collateral
        (map-set user-balances
            { user: tx-sender }
            { balance: (- (get balance user-balance) collateral-amount) }
        )

        (map-set positions
            { user: tx-sender, derivative-id: derivative-id }
            {
                position-type: position-type,
                amount: amount,
                entry-price: (get current-value derivative),
                collateral: collateral-amount
            }
        )
        (ok true)
    )
)

;; Report a migration event (oracle or authorized reporter)
(define-public (report-migration-event
    (region-id uint)
    (event-type (string-ascii 30))
    (severity uint)
    (affected-population uint))
    (let
        (
            (new-event-id (+ (var-get migration-event-counter) u1))
            (region-data (unwrap! (map-get? regions { region-id: region-id }) err-not-found))
            (oracle-auth (default-to { is-authorized: false } (map-get? authorized-oracles { oracle: tx-sender })))
        )
        (asserts! (or (is-eq tx-sender contract-owner) (get is-authorized oracle-auth)) err-unauthorized)
        (asserts! (<= severity u100) err-invalid-parameters)

        (map-set migration-events
            { event-id: new-event-id }
            {
                region-id: region-id,
                event-type: event-type,
                severity: severity,
                affected-population: affected-population,
                timestamp: stacks-block-height,
                reporter: tx-sender,
                verified: false
            }
        )
        (var-set migration-event-counter new-event-id)
        (ok new-event-id)
    )
)

;; Update region data (oracle function)
(define-public (update-region-data
    (region-id uint)
    (displacement-index uint)
    (population-flow int)
    (geopolitical-risk uint))
    (let
        (
            (region-data (unwrap! (map-get? regions { region-id: region-id }) err-not-found))
            (oracle-auth (default-to { is-authorized: false } (map-get? authorized-oracles { oracle: tx-sender })))
        )
        (asserts! (or (is-eq tx-sender contract-owner) (get is-authorized oracle-auth)) err-unauthorized)
        (asserts! (and (<= displacement-index u100) (<= geopolitical-risk u100)) err-invalid-parameters)

        (map-set regions
            { region-id: region-id }
            (merge region-data {
                displacement-index: displacement-index,
                population-flow: population-flow,
                geopolitical-risk: geopolitical-risk,
                last-updated: stacks-block-height
            })
        )
        (ok true)
    )
)

;; Settle a derivative at expiration
(define-public (settle-derivative (derivative-id uint))
    (let
        (
            (derivative (unwrap! (map-get? derivatives { derivative-id: derivative-id }) err-not-found))
            (region-data (unwrap! (map-get? regions { region-id: (get region-id derivative) }) err-not-found))
            (position (map-get? positions { user: tx-sender, derivative-id: derivative-id }))
        )
        (asserts! (>= stacks-block-height (get expiration derivative)) err-invalid-parameters)
        (asserts! (not (get is-settled derivative)) err-already-exists)

        ;; Mark derivative as settled
        (map-set derivatives
            { derivative-id: derivative-id }
            (merge derivative { is-settled: true })
        )

        ;; Calculate payout based on position (if user has one)
        (match position
            pos (let
                (
                    (payout (calculate-payout derivative region-data pos))
                    (user-balance (default-to { balance: u0 } (map-get? user-balances { user: tx-sender })))
                )
                (map-set user-balances
                    { user: tx-sender }
                    { balance: (+ (get balance user-balance) payout) }
                )
                (ok payout)
            )
            (ok u0)
        )
    )
)

;; Deposit funds for derivative trading
(define-public (deposit (amount uint))
    (let
        (
            (user-balance (default-to { balance: u0 } (map-get? user-balances { user: tx-sender })))
        )
        (asserts! (> amount u0) err-invalid-amount)

        (map-set user-balances
            { user: tx-sender }
            { balance: (+ (get balance user-balance) amount) }
        )
        (ok true)
    )
)

;; Withdraw available funds
(define-public (withdraw (amount uint))
    (let
        (
            (user-balance (default-to { balance: u0 } (map-get? user-balances { user: tx-sender })))
        )
        (asserts! (>= (get balance user-balance) amount) err-insufficient-balance)
        (asserts! (> amount u0) err-invalid-amount)

        (map-set user-balances
            { user: tx-sender }
            { balance: (- (get balance user-balance) amount) }
        )
        (ok true)
    )
)

;; Admin: Authorize an oracle
(define-public (authorize-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set authorized-oracles
            { oracle: oracle }
            { is-authorized: true }
        )
        (ok true)
    )
)

;; Admin: Revoke oracle authorization
(define-public (revoke-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set authorized-oracles
            { oracle: oracle }
            { is-authorized: false }
        )
        (ok true)
    )
)

;; Admin: Verify a migration event
(define-public (verify-migration-event (event-id uint))
    (let
        (
            (event-data (unwrap! (map-get? migration-events { event-id: event-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        (map-set migration-events
            { event-id: event-id }
            (merge event-data { verified: true })
        )
        (ok true)
    )
)

;; read only functions
;;

;; Get region information
(define-read-only (get-region (region-id uint))
    (map-get? regions { region-id: region-id })
)

;; Get derivative information
(define-read-only (get-derivative (derivative-id uint))
    (map-get? derivatives { derivative-id: derivative-id })
)

;; Get user position
(define-read-only (get-position (user principal) (derivative-id uint))
    (map-get? positions { user: user, derivative-id: derivative-id })
)

;; Get migration event
(define-read-only (get-migration-event (event-id uint))
    (map-get? migration-events { event-id: event-id })
)

;; Get user balance
(define-read-only (get-user-balance (user principal))
    (default-to { balance: u0 } (map-get? user-balances { user: user }))
)

;; Check if oracle is authorized
(define-read-only (is-oracle-authorized (oracle principal))
    (default-to { is-authorized: false } (map-get? authorized-oracles { oracle: oracle }))
)

;; Get contract statistics
(define-read-only (get-contract-stats)
    (ok {
        total-regions: (var-get region-counter),
        total-derivatives: (var-get derivative-counter),
        total-events: (var-get migration-event-counter),
        contract-paused: (var-get contract-paused)
    })
)

;; private functions
;;

;; Calculate payout for a settled derivative position
(define-private (calculate-payout
    (derivative { region-id: uint, derivative-type: (string-ascii 20), strike-value: uint, current-value: uint, expiration: uint, collateral: uint, creator: principal, is-settled: bool })
    (region { name: (string-ascii 50), displacement-index: uint, population-flow: int, geopolitical-risk: uint, last-updated: uint, is-active: bool })
    (position { position-type: (string-ascii 10), amount: uint, entry-price: uint, collateral: uint }))
    (let
        (
            (settlement-value (get-settlement-value (get derivative-type derivative) region))
            (profit-loss (if (is-eq (get position-type position) "long")
                (if (> settlement-value (get entry-price position))
                    (- settlement-value (get entry-price position))
                    u0
                )
                (if (> (get entry-price position) settlement-value)
                    (- (get entry-price position) settlement-value)
                    u0
                )
            ))
            (payout-amount (* profit-loss (get amount position)))
        )
        (+ (get collateral position) payout-amount)
    )
)

;; Get settlement value based on derivative type
(define-private (get-settlement-value
    (derivative-type (string-ascii 20))
    (region { name: (string-ascii 50), displacement-index: uint, population-flow: int, geopolitical-risk: uint, last-updated: uint, is-active: bool }))
    (if (is-eq derivative-type "displacement")
        (get displacement-index region)
        (if (is-eq derivative-type "risk")
            (get geopolitical-risk region)
            ;; For flow type, convert int to uint (abs value)
            (if (>= (get population-flow region) 0)
                (to-uint (get population-flow region))
                (to-uint (* (get population-flow region) -1))
            )
        )
    )
)
