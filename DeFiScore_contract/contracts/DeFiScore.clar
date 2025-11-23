;; title: DeFiScore
;; version: 1.0.0
;; summary: DeFi reputation and risk scoring system
;; description: Tracks protocol interaction history, liquidation events, and borrower default patterns
;;              to compute dynamic risk scores for DeFi participants

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-USER-NOT-FOUND (err u101))
(define-constant ERR-INVALID-AMOUNT (err u102))
(define-constant ERR-INVALID-SCORE (err u103))
(define-constant ERR-PROTOCOL-NOT-REGISTERED (err u104))
(define-constant ERR-ALREADY-REGISTERED (err u105))

;; Risk score thresholds
(define-constant INITIAL-SCORE u500)
(define-constant MAX-SCORE u1000)
(define-constant MIN-SCORE u0)
(define-constant LIQUIDATION-PENALTY u50)
(define-constant DEFAULT-PENALTY u100)
(define-constant GOOD-REPAYMENT-BONUS u10)
(define-constant INTERACTION-BONUS u5)

;; Data Variables
(define-data-var total-users uint u0)
(define-data-var total-protocols uint u0)

;; Data Maps

;; User reputation data
(define-map user-profiles
    principal
    {
        reputation-score: uint,
        total-interactions: uint,
        successful-repayments: uint,
        liquidation-count: uint,
        default-count: uint,
        total-borrowed: uint,
        total-repaid: uint,
        last-updated: uint,
        registered-at: uint
    }
)

;; Protocol registry - tracks authorized DeFi protocols
(define-map registered-protocols
    principal
    {
        name: (string-ascii 50),
        registered-at: uint,
        total-interactions: uint,
        is-active: bool
    }
)

;; Interaction history - tracks individual protocol interactions
(define-map interaction-records
    {user: principal, interaction-id: uint}
    {
        protocol: principal,
        interaction-type: (string-ascii 20),
        amount: uint,
        timestamp: uint,
        success: bool
    }
)

;; Liquidation events
(define-map liquidation-events
    {user: principal, liquidation-id: uint}
    {
        protocol: principal,
        liquidated-amount: uint,
        collateral-seized: uint,
        timestamp: uint
    }
)

;; Default events
(define-map default-events
    {user: principal, default-id: uint}
    {
        protocol: principal,
        defaulted-amount: uint,
        timestamp: uint,
        resolved: bool
    }
)

;; User interaction counters
(define-map user-interaction-count principal uint)
(define-map user-liquidation-count principal uint)
(define-map user-default-count principal uint)

;; Private Functions

;; Helper function to get minimum of two uints
(define-private (min (a uint) (b uint))
    (if (<= a b) a b)
)

;; Public Functions

;; Register a new user profile
(define-public (register-user)
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? user-profiles caller)) ERR-ALREADY-REGISTERED)
        (map-set user-profiles caller {
            reputation-score: INITIAL-SCORE,
            total-interactions: u0,
            successful-repayments: u0,
            liquidation-count: u0,
            default-count: u0,
            total-borrowed: u0,
            total-repaid: u0,
            last-updated: stacks-block-height,
            registered-at: stacks-block-height
        })
        (var-set total-users (+ (var-get total-users) u1))
        (ok true)
    )
)

;; Register a DeFi protocol (only contract owner)
(define-public (register-protocol (protocol principal) (name (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? registered-protocols protocol)) ERR-ALREADY-REGISTERED)
        (map-set registered-protocols protocol {
            name: name,
            registered-at: stacks-block-height,
            total-interactions: u0,
            is-active: true
        })
        (var-set total-protocols (+ (var-get total-protocols) u1))
        (ok true)
    )
)

;; Record a protocol interaction
(define-public (record-interaction
    (user principal)
    (protocol principal)
    (interaction-type (string-ascii 20))
    (amount uint))
    (let
        (
            (protocol-data (unwrap! (map-get? registered-protocols protocol) ERR-PROTOCOL-NOT-REGISTERED))
            (user-profile (unwrap! (map-get? user-profiles user) ERR-USER-NOT-FOUND))
            (interaction-count (default-to u0 (map-get? user-interaction-count user)))
        )
        (asserts! (get is-active protocol-data) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)

        ;; Record the interaction
        (map-set interaction-records
            {user: user, interaction-id: interaction-count}
            {
                protocol: protocol,
                interaction-type: interaction-type,
                amount: amount,
                timestamp: stacks-block-height,
                success: true
            }
        )

        ;; Update counters
        (map-set user-interaction-count user (+ interaction-count u1))

        ;; Update protocol stats
        (map-set registered-protocols protocol
            (merge protocol-data {total-interactions: (+ (get total-interactions protocol-data) u1)})
        )

        ;; Update user profile and increase score slightly for activity
        (map-set user-profiles user
            (merge user-profile {
                total-interactions: (+ (get total-interactions user-profile) u1),
                reputation-score: (min MAX-SCORE (+ (get reputation-score user-profile) INTERACTION-BONUS)),
                last-updated: stacks-block-height
            })
        )

        (ok interaction-count)
    )
)

;; Record a successful loan repayment
(define-public (record-repayment (user principal) (protocol principal) (amount uint))
    (let
        (
            (user-profile (unwrap! (map-get? user-profiles user) ERR-USER-NOT-FOUND))
            (protocol-data (unwrap! (map-get? registered-protocols protocol) ERR-PROTOCOL-NOT-REGISTERED))
        )
        (asserts! (get is-active protocol-data) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)

        ;; Update user profile with repayment bonus
        (map-set user-profiles user
            (merge user-profile {
                successful-repayments: (+ (get successful-repayments user-profile) u1),
                total-repaid: (+ (get total-repaid user-profile) amount),
                reputation-score: (min MAX-SCORE (+ (get reputation-score user-profile) GOOD-REPAYMENT-BONUS)),
                last-updated: stacks-block-height
            })
        )

        (ok true)
    )
)

;; Record a liquidation event
(define-public (record-liquidation
    (user principal)
    (protocol principal)
    (liquidated-amount uint)
    (collateral-seized uint))
    (let
        (
            (user-profile (unwrap! (map-get? user-profiles user) ERR-USER-NOT-FOUND))
            (protocol-data (unwrap! (map-get? registered-protocols protocol) ERR-PROTOCOL-NOT-REGISTERED))
            (liquidation-count (default-to u0 (map-get? user-liquidation-count user)))
            (current-score (get reputation-score user-profile))
            (new-score (if (>= current-score LIQUIDATION-PENALTY)
                          (- current-score LIQUIDATION-PENALTY)
                          MIN-SCORE))
        )
        (asserts! (get is-active protocol-data) ERR-NOT-AUTHORIZED)
        (asserts! (> liquidated-amount u0) ERR-INVALID-AMOUNT)

        ;; Record liquidation event
        (map-set liquidation-events
            {user: user, liquidation-id: liquidation-count}
            {
                protocol: protocol,
                liquidated-amount: liquidated-amount,
                collateral-seized: collateral-seized,
                timestamp: stacks-block-height
            }
        )

        ;; Update counters
        (map-set user-liquidation-count user (+ liquidation-count u1))

        ;; Update user profile with penalty
        (map-set user-profiles user
            (merge user-profile {
                liquidation-count: (+ (get liquidation-count user-profile) u1),
                reputation-score: new-score,
                last-updated: stacks-block-height
            })
        )

        (ok liquidation-count)
    )
)

;; Record a default event
(define-public (record-default (user principal) (protocol principal) (defaulted-amount uint))
    (let
        (
            (user-profile (unwrap! (map-get? user-profiles user) ERR-USER-NOT-FOUND))
            (protocol-data (unwrap! (map-get? registered-protocols protocol) ERR-PROTOCOL-NOT-REGISTERED))
            (default-count (default-to u0 (map-get? user-default-count user)))
            (current-score (get reputation-score user-profile))
            (new-score (if (>= current-score DEFAULT-PENALTY)
                          (- current-score DEFAULT-PENALTY)
                          MIN-SCORE))
        )
        (asserts! (get is-active protocol-data) ERR-NOT-AUTHORIZED)
        (asserts! (> defaulted-amount u0) ERR-INVALID-AMOUNT)

        ;; Record default event
        (map-set default-events
            {user: user, default-id: default-count}
            {
                protocol: protocol,
                defaulted-amount: defaulted-amount,
                timestamp: stacks-block-height,
                resolved: false
            }
        )

        ;; Update counters
        (map-set user-default-count user (+ default-count u1))

        ;; Update user profile with penalty
        (map-set user-profiles user
            (merge user-profile {
                default-count: (+ (get default-count user-profile) u1),
                reputation-score: new-score,
                last-updated: stacks-block-height
            })
        )

        (ok default-count)
    )
)

;; Resolve a default (partial score recovery)
(define-public (resolve-default (user principal) (default-id uint))
    (let
        (
            (user-profile (unwrap! (map-get? user-profiles user) ERR-USER-NOT-FOUND))
            (default-event (unwrap! (map-get? default-events {user: user, default-id: default-id}) ERR-USER-NOT-FOUND))
            (recovery-bonus (/ DEFAULT-PENALTY u2))
        )
        (asserts! (not (get resolved default-event)) ERR-NOT-AUTHORIZED)

        ;; Mark default as resolved
        (map-set default-events
            {user: user, default-id: default-id}
            (merge default-event {resolved: true})
        )

        ;; Partial score recovery
        (map-set user-profiles user
            (merge user-profile {
                reputation-score: (min MAX-SCORE (+ (get reputation-score user-profile) recovery-bonus)),
                last-updated: stacks-block-height
            })
        )

        (ok true)
    )
)

;; Update protocol status (only contract owner)
(define-public (update-protocol-status (protocol principal) (is-active bool))
    (let
        (
            (protocol-data (unwrap! (map-get? registered-protocols protocol) ERR-PROTOCOL-NOT-REGISTERED))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

        (map-set registered-protocols protocol
            (merge protocol-data {is-active: is-active})
        )

        (ok true)
    )
)

;; Read-only Functions

;; Get user reputation profile
(define-read-only (get-user-profile (user principal))
    (ok (map-get? user-profiles user))
)

;; Get user reputation score
(define-read-only (get-reputation-score (user principal))
    (ok (get reputation-score (unwrap! (map-get? user-profiles user) ERR-USER-NOT-FOUND)))
)

;; Get protocol information
(define-read-only (get-protocol-info (protocol principal))
    (ok (map-get? registered-protocols protocol))
)

;; Get interaction details
(define-read-only (get-interaction (user principal) (interaction-id uint))
    (ok (map-get? interaction-records {user: user, interaction-id: interaction-id}))
)

;; Get liquidation details
(define-read-only (get-liquidation (user principal) (liquidation-id uint))
    (ok (map-get? liquidation-events {user: user, liquidation-id: liquidation-id}))
)

;; Get default details
(define-read-only (get-default (user principal) (default-id uint))
    (ok (map-get? default-events {user: user, default-id: default-id}))
)

;; Get user interaction count
(define-read-only (get-user-interaction-count (user principal))
    (ok (default-to u0 (map-get? user-interaction-count user)))
)

;; Get user liquidation count
(define-read-only (get-user-liquidation-count (user principal))
    (ok (default-to u0 (map-get? user-liquidation-count user)))
)

;; Get user default count
(define-read-only (get-user-default-count (user principal))
    (ok (default-to u0 (map-get? user-default-count user)))
)

;; Calculate risk tier based on score
(define-read-only (get-risk-tier (user principal))
    (let
        (
            (score (get reputation-score (unwrap! (map-get? user-profiles user) ERR-USER-NOT-FOUND)))
        )
        (ok
            (if (>= score u800)
                "low-risk"
                (if (>= score u600)
                    "medium-risk"
                    (if (>= score u400)
                        "high-risk"
                        "very-high-risk"
                    )
                )
            )
        )
    )
)

;; Get total statistics
(define-read-only (get-total-users)
    (ok (var-get total-users))
)

(define-read-only (get-total-protocols)
    (ok (var-get total-protocols))
)

;; Check if user is registered
(define-read-only (is-user-registered (user principal))
    (ok (is-some (map-get? user-profiles user)))
)

;; Check if protocol is registered and active
(define-read-only (is-protocol-active (protocol principal))
    (match (map-get? registered-protocols protocol)
        protocol-data (ok (get is-active protocol-data))
        (ok false)
    )
)
