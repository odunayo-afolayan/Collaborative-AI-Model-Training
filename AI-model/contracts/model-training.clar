;; Collaborative AI Model Training Smart Contract
;; Enables decentralized AI model training with contributor rewards and governance

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-balance (err u105))
(define-constant err-model-not-active (err u106))
(define-constant err-invalid-status (err u107))
(define-constant err-already-contributed (err u108))
(define-constant err-invalid-quality (err u109))
(define-constant err-invalid-input (err u110))

;; Data Variables
(define-data-var model-counter uint u0)
(define-data-var min-contribution-reward uint u100)
(define-data-var platform-fee-percent uint u5)

;; Data Maps
(define-map models
    { model-id: uint }
    {
        creator: principal,
        name: (string-ascii 50),
        description: (string-ascii 200),
        total-contributions: uint,
        reward-pool: uint,
        status: (string-ascii 20),
        created-at: uint,
        min-quality-score: uint
    }
)

(define-map contributions
    { model-id: uint, contributor: principal }
    {
        data-hash: (string-ascii 64),
        quality-score: uint,
        reward-earned: uint,
        contributed-at: uint,
        verified: bool
    }
)

(define-map model-contributors
    { model-id: uint, contributor: principal }
    { contributed: bool }
)

(define-map contributor-stats
    { contributor: principal }
    {
        total-contributions: uint,
        total-rewards: uint,
        reputation-score: uint
    }
)

(define-map model-validators
    { model-id: uint, validator: principal }
    { is-validator: bool }
)

;; Read-only functions
(define-read-only (get-model (model-id uint))
    (ok (map-get? models { model-id: model-id }))
)

(define-read-only (get-contribution (model-id uint) (contributor principal))
    (ok (map-get? contributions { model-id: model-id, contributor: contributor }))
)

(define-read-only (get-contributor-stats (contributor principal))
    (ok (map-get? contributor-stats { contributor: contributor }))
)

(define-read-only (has-contributed (model-id uint) (contributor principal))
    (ok (default-to false (get contributed (map-get? model-contributors 
        { model-id: model-id, contributor: contributor }))))
)

(define-read-only (is-validator (model-id uint) (validator principal))
    (ok (default-to false (get is-validator (map-get? model-validators 
        { model-id: model-id, validator: validator }))))
)

(define-read-only (get-model-counter)
    (ok (var-get model-counter))
)

(define-read-only (get-platform-fee)
    (ok (var-get platform-fee-percent))
)

;; Private functions
(define-private (calculate-reward (quality-score uint) (reward-pool uint) (total-contribs uint))
    (let
        (
            (base-reward (/ reward-pool (+ total-contribs u1)))
            (quality-multiplier (/ (* quality-score u100) u100))
        )
        (/ (* base-reward quality-multiplier) u100)
    )
)

(define-private (update-contributor-stats (contributor principal) (reward uint))
    (let
        (
            (current-stats (default-to 
                { total-contributions: u0, total-rewards: u0, reputation-score: u0 }
                (map-get? contributor-stats { contributor: contributor })))
        )
        (map-set contributor-stats
            { contributor: contributor }
            {
                total-contributions: (+ (get total-contributions current-stats) u1),
                total-rewards: (+ (get total-rewards current-stats) reward),
                reputation-score: (+ (get reputation-score current-stats) u1)
            }
        )
    )
)

(define-private (is-valid-string (input (string-ascii 200)))
    (> (len input) u0)
)

(define-private (is-valid-hash (hash (string-ascii 64)))
    (is-eq (len hash) u64)
)

;; Public functions
(define-public (create-model (name (string-ascii 50)) (description (string-ascii 200)) 
                            (reward-pool uint) (min-quality uint))
    (begin
        (asserts! (and (> (len name) u0) (<= (len name) u50)) err-invalid-input)
        (asserts! (and (> (len description) u0) (<= (len description) u200)) err-invalid-input)
        (asserts! (> reward-pool u0) err-invalid-amount)
        (asserts! (<= min-quality u100) err-invalid-quality)
        (try! (stx-transfer? reward-pool tx-sender (as-contract tx-sender)))
        (let
            (
                (new-model-id (+ (var-get model-counter) u1))
            )
            (map-set models
                { model-id: new-model-id }
                {
                    creator: tx-sender,
                    name: name,
                    description: description,
                    total-contributions: u0,
                    reward-pool: reward-pool,
                    status: "active",
                    created-at: block-height,
                    min-quality-score: min-quality
                }
            )
            (map-set model-validators
                { model-id: new-model-id, validator: tx-sender }
                { is-validator: true }
            )
            (var-set model-counter new-model-id)
            (ok new-model-id)
        )
    )
)

(define-public (contribute-data (model-id uint) (data-hash (string-ascii 64)) (quality-score uint))
    (begin
        (asserts! (is-eq (len data-hash) u64) err-invalid-input)
        (let
            (
                (model (unwrap! (map-get? models { model-id: model-id }) err-not-found))
                (already-contributed (unwrap! (has-contributed model-id tx-sender) err-not-found))
            )
            (asserts! (is-eq (get status model) "active") err-model-not-active)
            (asserts! (not already-contributed) err-already-contributed)
            (asserts! (and (>= quality-score (get min-quality-score model)) 
                          (<= quality-score u100)) err-invalid-quality)
            (map-set contributions
                { model-id: model-id, contributor: tx-sender }
                {
                    data-hash: data-hash,
                    quality-score: quality-score,
                    reward-earned: u0,
                    contributed-at: block-height,
                    verified: false
                }
            )
            (map-set model-contributors
                { model-id: model-id, contributor: tx-sender }
                { contributed: true }
            )
            (map-set models
                { model-id: model-id }
                (merge model { total-contributions: (+ (get total-contributions model) u1) })
            )
            (ok true)
        )
    )
)

(define-public (verify-contribution (model-id uint) (contributor principal))
    (begin
        (asserts! (> model-id u0) err-invalid-input)
        (let
            (
                (model (unwrap! (map-get? models { model-id: model-id }) err-not-found))
                (contribution (unwrap! (map-get? contributions 
                    { model-id: model-id, contributor: contributor }) err-not-found))
                (is-valid-validator (unwrap! (is-validator model-id tx-sender) err-not-found))
            )
            (asserts! is-valid-validator err-unauthorized)
            (asserts! (not (get verified contribution)) err-already-exists)
            (let
                (
                    (reward (calculate-reward (get quality-score contribution) 
                            (get reward-pool model) (get total-contributions model)))
                )
                (try! (as-contract (stx-transfer? reward tx-sender contributor)))
                (map-set contributions
                    { model-id: model-id, contributor: contributor }
                    (merge contribution { verified: true, reward-earned: reward })
                )
                (update-contributor-stats contributor reward)
                (ok reward)
            )
        )
    )
)

(define-public (add-validator (model-id uint) (validator principal))
    (begin
        (asserts! (> model-id u0) err-invalid-input)
        (let
            (
                (model (unwrap! (map-get? models { model-id: model-id }) err-not-found))
            )
            (asserts! (is-eq tx-sender (get creator model)) err-unauthorized)
            (map-set model-validators
                { model-id: model-id, validator: validator }
                { is-validator: true }
            )
            (ok true)
        )
    )
)

(define-public (update-model-status (model-id uint) (new-status (string-ascii 20)))
    (begin
        (asserts! (> model-id u0) err-invalid-input)
        (asserts! (and (> (len new-status) u0) (<= (len new-status) u20)) err-invalid-input)
        (let
            (
                (model (unwrap! (map-get? models { model-id: model-id }) err-not-found))
            )
            (asserts! (is-eq tx-sender (get creator model)) err-unauthorized)
            (map-set models
                { model-id: model-id }
                (merge model { status: new-status })
            )
            (ok true)
        )
    )
)

(define-public (add-funds-to-pool (model-id uint) (amount uint))
    (begin
        (asserts! (> model-id u0) err-invalid-input)
        (asserts! (> amount u0) err-invalid-amount)
        (let
            (
                (model (unwrap! (map-get? models { model-id: model-id }) err-not-found))
            )
            (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
            (map-set models
                { model-id: model-id }
                (merge model { reward-pool: (+ (get reward-pool model) amount) })
            )
            (ok true)
        )
    )
)

(define-public (set-min-contribution-reward (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        (var-set min-contribution-reward amount)
        (ok true)
    )
)

(define-public (set-platform-fee (fee-percent uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= fee-percent u100) err-invalid-amount)
        (var-set platform-fee-percent fee-percent)
        (ok true)
    )
)

(define-public (withdraw-remaining-pool (model-id uint))
    (begin
        (asserts! (> model-id u0) err-invalid-input)
        (let
            (
                (model (unwrap! (map-get? models { model-id: model-id }) err-not-found))
            )
            (asserts! (is-eq tx-sender (get creator model)) err-unauthorized)
            (asserts! (is-eq (get status model) "completed") err-invalid-status)
            (let
                (
                    (remaining (get reward-pool model))
                )
                (asserts! (> remaining u0) err-insufficient-balance)
                (try! (as-contract (stx-transfer? remaining tx-sender (get creator model))))
                (map-set models
                    { model-id: model-id }
                    (merge model { reward-pool: u0 })
                )
                (ok remaining)
            )
        )
    )
)