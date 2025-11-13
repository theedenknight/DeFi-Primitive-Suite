;; Cryptoeconomic Primitive Library
;; A comprehensive library of reusable cryptoeconomic building blocks

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-AMOUNT (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-NOT-FOUND (err u104))
(define-constant ERR-INVALID-PERIOD (err u105))
(define-constant ERR-LOCK-ACTIVE (err u106))
(define-constant ERR-LOCK-EXPIRED (err u107))
(define-constant ERR-SLASHING-FAILED (err u108))
(define-constant ERR-INVALID-RATE (err u109))
(define-constant ERR-ZERO-ADDRESS (err u110))
(define-constant ERR-INVALID-TIMESTAMP (err u111))
(define-constant ERR-CALCULATION-OVERFLOW (err u112))
(define-constant ERR-INVALID-PARAMETER (err u113))
(define-constant ERR-COOLDOWN-ACTIVE (err u114))
(define-constant ERR-INVALID-CURVE (err u115))
(define-constant ERR-INVALID-STRING (err u116))

(define-constant MAX-UINT u340282366920938463463374607431768211455)
(define-constant PRECISION u1000000)
(define-constant BLOCKS-PER-YEAR u52560)
(define-constant MAX-LOCK-PERIOD u52560)
(define-constant MIN-STAKE-AMOUNT u1000000)
(define-constant MAX-SLASH-PERCENTAGE u100)

;; Data Variables
(define-data-var contract-paused bool false)
(define-data-var total-staked uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var bonding-curve-slope uint u100)
(define-data-var bonding-curve-intercept uint u1000000)

;; Data Maps

;; Staking Records
(define-map stakes
    { staker: principal }
    {
        amount: uint,
        start-block: uint,
        lock-period: uint,
        rewards-earned: uint,
        last-claim-block: uint
    }
)

;; Time-locked Balances
(define-map time-locks
    { owner: principal, lock-id: uint }
    {
        amount: uint,
        unlock-block: uint,
        released: bool
    }
)

(define-map lock-counter { owner: principal } { count: uint })

;; Bonding Curve Positions
(define-map bonding-positions
    { holder: principal }
    {
        token-balance: uint,
        collateral-deposited: uint,
        entry-price: uint
    }
)

;; Slashing Records
(define-map slash-records
    { staker: principal, slash-id: uint }
    {
        amount: uint,
        reason: (string-ascii 256),
        block-height: uint,
        slasher: principal
    }
)

(define-map slash-counter { staker: principal } { count: uint })

;; Governance Proposals
(define-map proposals
    { proposal-id: uint }
    {
        proposer: principal,
        title: (string-ascii 256),
        votes-for: uint,
        votes-against: uint,
        end-block: uint,
        executed: bool
    }
)

(define-data-var proposal-counter uint u0)

;; Voting Power
(define-map voting-power
    { voter: principal, proposal-id: uint }
    { power: uint, voted: bool }
)

;; Fee Accumulator
(define-map fee-balances
    { recipient: principal }
    { amount: uint }
)

;; Reward Multipliers
(define-map reward-multipliers
    { staker: principal }
    { multiplier: uint }
)

;; Cooldown Periods
(define-map cooldowns
    { user: principal, action: (string-ascii 64) }
    { end-block: uint }
)

;; Read-only Functions

(define-read-only (get-stake (staker principal))
    (map-get? stakes { staker: staker })
)

(define-read-only (get-time-lock (owner principal) (lock-id uint))
    (map-get? time-locks { owner: owner, lock-id: lock-id })
)

(define-read-only (get-bonding-position (holder principal))
    (map-get? bonding-positions { holder: holder })
)

(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals { proposal-id: proposal-id })
)

(define-read-only (get-voting-power (voter principal) (proposal-id uint))
    (map-get? voting-power { voter: voter, proposal-id: proposal-id })
)

(define-read-only (get-fee-balance (recipient principal))
    (default-to u0 (get amount (map-get? fee-balances { recipient: recipient })))
)

(define-read-only (get-total-staked)
    (var-get total-staked)
)

(define-read-only (get-contract-paused)
    (var-get contract-paused)
)

(define-read-only (get-current-block-height)
    stacks-block-height
)

(define-read-only (calculate-bonding-curve-price (supply uint))
    (let
        (
            (slope (var-get bonding-curve-slope))
            (intercept (var-get bonding-curve-intercept))
            (price-raw (+ intercept (* slope supply)))
        )
        (ok (/ price-raw PRECISION))
    )
)

(define-read-only (calculate-staking-rewards (staker principal))
    (match (get-stake staker)
        stake-data
        (let
            (
                (current-height stacks-block-height)
                (blocks-staked (- current-height (get last-claim-block stake-data)))
                (stake-amount (get amount stake-data))
                (multiplier (default-to PRECISION (get multiplier (map-get? reward-multipliers { staker: staker }))))
                (base-reward (/ (* stake-amount blocks-staked) BLOCKS-PER-YEAR))
                (adjusted-reward (/ (* base-reward multiplier) PRECISION))
            )
            (ok adjusted-reward)
        )
        (ok u0)
    )
)

(define-read-only (get-lock-count (owner principal))
    (default-to u0 (get count (map-get? lock-counter { owner: owner })))
)

(define-read-only (is-lock-expired (owner principal) (lock-id uint))
    (match (get-time-lock owner lock-id)
        lock-data
        (ok (>= stacks-block-height (get unlock-block lock-data)))
        (ok false)
    )
)

(define-read-only (check-cooldown (user principal) (action (string-ascii 64)))
    (match (map-get? cooldowns { user: user, action: action })
        cooldown-data
        (ok (>= stacks-block-height (get end-block cooldown-data)))
        (ok true)
    )
)

;; Private Functions

(define-private (is-valid-amount (amount uint))
    (and (> amount u0) (<= amount MAX-UINT))
)

(define-private (is-valid-address (address principal))
    (not (is-eq address (as-contract tx-sender)))
)

(define-private (is-contract-owner)
    (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-valid-string (str (string-ascii 256)))
    (> (len str) u0)
)

(define-private (is-valid-action-string (str (string-ascii 64)))
    (> (len str) u0)
)

(define-private (safe-add (a uint) (b uint))
    (let ((result (+ a b)))
        (if (<= result MAX-UINT)
            (ok result)
            ERR-CALCULATION-OVERFLOW
        )
    )
)

(define-private (safe-sub (a uint) (b uint))
    (if (>= a b)
        (ok (- a b))
        ERR-INSUFFICIENT-BALANCE
    )
)

(define-private (safe-mul (a uint) (b uint))
    (let ((result (* a b)))
        (if (<= result MAX-UINT)
            (ok result)
            ERR-CALCULATION-OVERFLOW
        )
    )
)

;; Public Functions

;; Staking Primitives

(define-public (stake (amount uint) (lock-period uint))
    (let
        (
            (staker tx-sender)
            (current-block stacks-block-height)
        )
        (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (is-valid-amount amount) ERR-INVALID-AMOUNT)
        (asserts! (>= amount MIN-STAKE-AMOUNT) ERR-INVALID-AMOUNT)
        (asserts! (<= lock-period MAX-LOCK-PERIOD) ERR-INVALID-PERIOD)
        (asserts! (> lock-period u0) ERR-INVALID-PERIOD)
        (asserts! (is-none (get-stake staker)) ERR-ALREADY-EXISTS)
        
        (try! (stx-transfer? amount staker (as-contract tx-sender)))
        
        (map-set stakes
            { staker: staker }
            {
                amount: amount,
                start-block: current-block,
                lock-period: lock-period,
                rewards-earned: u0,
                last-claim-block: current-block
            }
        )
        
        (var-set total-staked (+ (var-get total-staked) amount))
        (ok true)
    )
)

(define-public (unstake)
    (let
        (
            (staker tx-sender)
            (stake-data (unwrap! (get-stake staker) ERR-NOT-FOUND))
            (unlock-block (+ (get start-block stake-data) (get lock-period stake-data)))
            (stake-amount (get amount stake-data))
            (current-height stacks-block-height)
        )
        (asserts! (>= current-height unlock-block) ERR-LOCK-ACTIVE)
        
        (try! (as-contract (stx-transfer? stake-amount tx-sender staker)))
        
        (map-delete stakes { staker: staker })
        (var-set total-staked (- (var-get total-staked) stake-amount))
        (ok stake-amount)
    )
)

(define-public (claim-staking-rewards)
    (let
        (
            (staker tx-sender)
            (stake-data (unwrap! (get-stake staker) ERR-NOT-FOUND))
            (rewards (unwrap! (calculate-staking-rewards staker) ERR-CALCULATION-OVERFLOW))
            (current-height stacks-block-height)
        )
        (asserts! (> rewards u0) ERR-INVALID-AMOUNT)
        
        (map-set stakes
            { staker: staker }
            (merge stake-data {
                rewards-earned: (+ (get rewards-earned stake-data) rewards),
                last-claim-block: current-height
            })
        )
        
        (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) rewards))
        (ok rewards)
    )
)

;; Time-lock Primitives

(define-public (create-time-lock (amount uint) (unlock-block uint))
    (let
        (
            (owner tx-sender)
            (current-count (get-lock-count owner))
            (lock-id (+ current-count u1))
            (current-height stacks-block-height)
        )
        (asserts! (is-valid-amount amount) ERR-INVALID-AMOUNT)
        (asserts! (> unlock-block current-height) ERR-INVALID-TIMESTAMP)
        
        (try! (stx-transfer? amount owner (as-contract tx-sender)))
        
        (map-set time-locks
            { owner: owner, lock-id: lock-id }
            {
                amount: amount,
                unlock-block: unlock-block,
                released: false
            }
        )
        
        (map-set lock-counter { owner: owner } { count: lock-id })
        (ok lock-id)
    )
)

(define-public (release-time-lock (lock-id uint))
    (let
        (
            (owner tx-sender)
            (lock-data (unwrap! (get-time-lock owner lock-id) ERR-NOT-FOUND))
            (current-height stacks-block-height)
        )
        (asserts! (>= current-height (get unlock-block lock-data)) ERR-LOCK-ACTIVE)
        (asserts! (not (get released lock-data)) ERR-ALREADY-EXISTS)
        
        (try! (as-contract (stx-transfer? (get amount lock-data) tx-sender owner)))
        
        (map-set time-locks
            { owner: owner, lock-id: lock-id }
            (merge lock-data { released: true })
        )
        (ok (get amount lock-data))
    )
)

;; Bonding Curve Primitives

(define-public (buy-from-bonding-curve (amount uint))
    (let
        (
            (buyer tx-sender)
            (current-supply (default-to u0 (get token-balance (get-bonding-position buyer))))
            (price (unwrap! (calculate-bonding-curve-price current-supply) ERR-CALCULATION-OVERFLOW))
            (cost (unwrap! (safe-mul price amount) ERR-CALCULATION-OVERFLOW))
        )
        (asserts! (is-valid-amount amount) ERR-INVALID-AMOUNT)
        (asserts! (is-valid-amount cost) ERR-INVALID-AMOUNT)
        
        (try! (stx-transfer? cost buyer (as-contract tx-sender)))
        
        (match (get-bonding-position buyer)
            position
            (map-set bonding-positions
                { holder: buyer }
                {
                    token-balance: (+ (get token-balance position) amount),
                    collateral-deposited: (+ (get collateral-deposited position) cost),
                    entry-price: (/ (+ (get collateral-deposited position) cost) (+ (get token-balance position) amount))
                }
            )
            (map-set bonding-positions
                { holder: buyer }
                {
                    token-balance: amount,
                    collateral-deposited: cost,
                    entry-price: price
                }
            )
        )
        (ok amount)
    )
)

(define-public (sell-to-bonding-curve (amount uint))
    (let
        (
            (seller tx-sender)
            (position (unwrap! (get-bonding-position seller) ERR-NOT-FOUND))
            (current-supply (get token-balance position))
            (price (unwrap! (calculate-bonding-curve-price (- current-supply amount)) ERR-CALCULATION-OVERFLOW))
            (proceeds (unwrap! (safe-mul price amount) ERR-CALCULATION-OVERFLOW))
        )
        (asserts! (is-valid-amount amount) ERR-INVALID-AMOUNT)
        (asserts! (>= current-supply amount) ERR-INSUFFICIENT-BALANCE)
        
        (try! (as-contract (stx-transfer? proceeds tx-sender seller)))
        
        (map-set bonding-positions
            { holder: seller }
            {
                token-balance: (- current-supply amount),
                collateral-deposited: (if (>= (get collateral-deposited position) proceeds)
                    (- (get collateral-deposited position) proceeds)
                    u0
                ),
                entry-price: (get entry-price position)
            }
        )
        (ok proceeds)
    )
)

;; Slashing Primitives

(define-public (slash-stake (staker principal) (percentage uint) (reason (string-ascii 256)))
    (let
        (
            (stake-data (unwrap! (get-stake staker) ERR-NOT-FOUND))
            (slash-amount (/ (* (get amount stake-data) percentage) u100))
            (remaining-amount (- (get amount stake-data) slash-amount))
            (current-slash-count (default-to u0 (get count (map-get? slash-counter { staker: staker }))))
            (slash-id (+ current-slash-count u1))
            (current-height stacks-block-height)
        )
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (is-valid-address staker) ERR-ZERO-ADDRESS)
        (asserts! (is-valid-string reason) ERR-INVALID-STRING)
        (asserts! (<= percentage MAX-SLASH-PERCENTAGE) ERR-INVALID-PARAMETER)
        (asserts! (> percentage u0) ERR-INVALID-PARAMETER)
        (asserts! (> slash-amount u0) ERR-INVALID-AMOUNT)
        
        (map-set stakes
            { staker: staker }
            (merge stake-data { amount: remaining-amount })
        )
        
        (map-set slash-records
            { staker: staker, slash-id: slash-id }
            {
                amount: slash-amount,
                reason: reason,
                block-height: current-height,
                slasher: tx-sender
            }
        )
        
        (map-set slash-counter { staker: staker } { count: slash-id })
        (var-set total-staked (- (var-get total-staked) slash-amount))
        (ok slash-amount)
    )
)

;; Governance Primitives

(define-public (create-proposal (title (string-ascii 256)) (voting-period uint))
    (let
        (
            (proposal-id (+ (var-get proposal-counter) u1))
            (current-height stacks-block-height)
            (end-block (+ current-height voting-period))
        )
        (asserts! (is-valid-string title) ERR-INVALID-STRING)
        (asserts! (> voting-period u0) ERR-INVALID-PERIOD)
        (asserts! (<= voting-period MAX-LOCK-PERIOD) ERR-INVALID-PERIOD)
        
        (map-set proposals
            { proposal-id: proposal-id }
            {
                proposer: tx-sender,
                title: title,
                votes-for: u0,
                votes-against: u0,
                end-block: end-block,
                executed: false
            }
        )
        
        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (voter tx-sender)
            (proposal (unwrap! (get-proposal proposal-id) ERR-NOT-FOUND))
            (stake-data (unwrap! (get-stake voter) ERR-NOT-FOUND))
            (vote-power (get amount stake-data))
            (existing-vote (map-get? voting-power { voter: voter, proposal-id: proposal-id }))
            (current-height stacks-block-height)
        )
        (asserts! (< current-height (get end-block proposal)) ERR-INVALID-PERIOD)
        (asserts! (is-none existing-vote) ERR-ALREADY-EXISTS)
        (asserts! (> vote-power u0) ERR-INVALID-AMOUNT)
        
        (map-set voting-power
            { voter: voter, proposal-id: proposal-id }
            { power: vote-power, voted: true }
        )
        
        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal {
                votes-for: (if vote-for (+ (get votes-for proposal) vote-power) (get votes-for proposal)),
                votes-against: (if vote-for (get votes-against proposal) (+ (get votes-against proposal) vote-power))
            })
        )
        (ok true)
    )
)

;; Fee Distribution Primitives

(define-public (distribute-fee (recipient principal) (amount uint))
    (let
        (
            (current-balance (get-fee-balance recipient))
        )
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (is-valid-amount amount) ERR-INVALID-AMOUNT)
        (asserts! (is-valid-address recipient) ERR-ZERO-ADDRESS)
        
        (map-set fee-balances
            { recipient: recipient }
            { amount: (+ current-balance amount) }
        )
        (ok true)
    )
)

(define-public (claim-fees)
    (let
        (
            (recipient tx-sender)
            (amount (get-fee-balance recipient))
        )
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        
        (try! (as-contract (stx-transfer? amount tx-sender recipient)))
        
        (map-set fee-balances
            { recipient: recipient }
            { amount: u0 }
        )
        (ok amount)
    )
)

;; Reward Multiplier Primitives

(define-public (set-reward-multiplier (staker principal) (multiplier uint))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (is-valid-address staker) ERR-ZERO-ADDRESS)
        (asserts! (> multiplier u0) ERR-INVALID-PARAMETER)
        (asserts! (<= multiplier (* PRECISION u10)) ERR-INVALID-PARAMETER)
        
        (map-set reward-multipliers
            { staker: staker }
            { multiplier: multiplier }
        )
        (ok true)
    )
)

;; Cooldown Primitives

(define-public (set-cooldown (action (string-ascii 64)) (duration uint))
    (let
        (
            (user tx-sender)
            (current-height stacks-block-height)
            (end-block (+ current-height duration))
        )
        (asserts! (is-valid-action-string action) ERR-INVALID-STRING)
        (asserts! (> duration u0) ERR-INVALID-PERIOD)
        (asserts! (<= duration MAX-LOCK-PERIOD) ERR-INVALID-PERIOD)
        
        (map-set cooldowns
            { user: user, action: action }
            { end-block: end-block }
        )
        (ok end-block)
    )
)

;; Admin Functions

(define-public (set-bonding-curve-parameters (slope uint) (intercept uint))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (> slope u0) ERR-INVALID-PARAMETER)
        (asserts! (> intercept u0) ERR-INVALID-PARAMETER)
        
        (var-set bonding-curve-slope slope)
        (var-set bonding-curve-intercept intercept)
        (ok true)
    )
)

(define-public (toggle-contract-pause)
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (var-set contract-paused (not (var-get contract-paused)))
        (ok (var-get contract-paused))
    )
)

(define-public (emergency-withdraw (amount uint))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (is-valid-amount amount) ERR-INVALID-AMOUNT)
        (as-contract (stx-transfer? amount tx-sender CONTRACT-OWNER))
    )
)