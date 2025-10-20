;; Swink - Gaming Guild Management System
;; A comprehensive smart contract for managing gaming guilds, scholar programs, and earnings distribution

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_PARAMS (err u103))
(define-constant ERR_INSUFFICIENT_FUNDS (err u104))
(define-constant ERR_INVALID_SPLIT (err u105))
(define-constant ERR_SCHOLAR_LIMIT_REACHED (err u106))
(define-constant ERR_NOT_ACTIVE (err u107))
(define-constant ERR_COOLDOWN_ACTIVE (err u108))
(define-constant ERR_INVALID_STATUS (err u109))
(define-constant ERR_PERFORMANCE_THRESHOLD (err u110))

;; Maximum values for security
(define-constant MAX_SCHOLARS_PER_GUILD u100)
(define-constant MAX_REVENUE_SPLIT u10000) ;; 100% in basis points
(define-constant MIN_SCHOLARSHIP_DURATION u144) ;; ~1 day in blocks
(define-constant CLAIM_COOLDOWN u144) ;; ~1 day in blocks
(define-constant PERFORMANCE_DECIMALS u100)

;; Data Variables
(define-data-var contract-paused bool false)
(define-data-var guild-id-nonce uint u0)
(define-data-var scholar-id-nonce uint u0)
(define-data-var platform-fee-bps uint u250) ;; 2.5% default platform fee

;; Guild Status Types
(define-constant GUILD_STATUS_ACTIVE u1)
(define-constant GUILD_STATUS_INACTIVE u2)
(define-constant GUILD_STATUS_SUSPENDED u3)

;; Scholar Status Types
(define-constant SCHOLAR_STATUS_PENDING u1)
(define-constant SCHOLAR_STATUS_ACTIVE u2)
(define-constant SCHOLAR_STATUS_COMPLETED u3)
(define-constant SCHOLAR_STATUS_TERMINATED u4)

;; Data Maps

;; Guild registry
(define-map guilds
    { guild-id: uint }
    {
        owner: principal,
        name: (string-ascii 50),
        total-scholars: uint,
        total-earnings: uint,
        total-distributed: uint,
        status: uint,
        created-at: uint,
        metadata-url: (string-ascii 256)
    }
)

;; Guild revenue split configuration (in basis points, 10000 = 100%)
(define-map guild-revenue-splits
    { guild-id: uint }
    {
        scholar-split: uint,
        guild-split: uint,
        manager-split: uint
    }
)

;; Scholar programs
(define-map scholars
    { scholar-id: uint }
    {
        guild-id: uint,
        scholar-address: principal,
        status: uint,
        earnings-accumulated: uint,
        earnings-claimed: uint,
        performance-score: uint,
        start-block: uint,
        end-block: uint,
        last-claim-block: uint
    }
)

;; Track scholars by guild
(define-map guild-scholars
    { guild-id: uint, scholar-address: principal }
    { scholar-id: uint, active: bool }
)

;; Guild manager assignments
(define-map guild-managers
    { guild-id: uint, manager: principal }
    { authorized: bool, earnings-accumulated: uint, earnings-claimed: uint }
)

;; NFT asset lending tracking
(define-map asset-loans
    { guild-id: uint, asset-contract: principal, asset-id: uint }
    {
        scholar-address: principal,
        loaned-at: uint,
        return-by: uint,
        returned: bool
    }
)

;; Performance tracking
(define-map performance-records
    { scholar-id: uint, period: uint }
    {
        games-played: uint,
        earnings-generated: uint,
        performance-score: uint,
        recorded-at: uint
    }
)

;; Treasury balances
(define-map guild-treasuries
    { guild-id: uint }
    { balance: uint }
)

;; Platform treasury
(define-data-var platform-treasury uint u0)

;; Read-only functions

(define-read-only (get-guild (guild-id uint))
    (map-get? guilds { guild-id: guild-id })
)

(define-read-only (get-guild-revenue-split (guild-id uint))
    (map-get? guild-revenue-splits { guild-id: guild-id })
)

(define-read-only (get-scholar (scholar-id uint))
    (map-get? scholars { scholar-id: scholar-id })
)

(define-read-only (get-guild-scholar (guild-id uint) (scholar-address principal))
    (map-get? guild-scholars { guild-id: guild-id, scholar-address: scholar-address })
)

(define-read-only (is-guild-manager (guild-id uint) (manager principal))
    (default-to false
        (get authorized (map-get? guild-managers { guild-id: guild-id, manager: manager }))
    )
)

(define-read-only (get-manager-earnings (guild-id uint) (manager principal))
    (map-get? guild-managers { guild-id: guild-id, manager: manager })
)

(define-read-only (get-asset-loan (guild-id uint) (asset-contract principal) (asset-id uint))
    (map-get? asset-loans { guild-id: guild-id, asset-contract: asset-contract, asset-id: asset-id })
)

(define-read-only (get-performance-record (scholar-id uint) (period uint))
    (map-get? performance-records { scholar-id: scholar-id, period: period })
)

(define-read-only (get-guild-treasury (guild-id uint))
    (default-to u0
        (get balance (map-get? guild-treasuries { guild-id: guild-id }))
    )
)

(define-read-only (get-platform-treasury)
    (var-get platform-treasury)
)

(define-read-only (is-contract-paused)
    (var-get contract-paused)
)

(define-read-only (calculate-earnings-distribution (amount uint) (guild-id uint))
    (let
        (
            (splits (unwrap! (get-guild-revenue-split guild-id) ERR_NOT_FOUND))
            (platform-fee (/ (* amount (var-get platform-fee-bps)) u10000))
            (distributable (- amount platform-fee))
            (scholar-amount (/ (* distributable (get scholar-split splits)) u10000))
            (guild-amount (/ (* distributable (get guild-split splits)) u10000))
            (manager-amount (/ (* distributable (get manager-split splits)) u10000))
        )
        (ok {
            platform-fee: platform-fee,
            scholar-amount: scholar-amount,
            guild-amount: guild-amount,
            manager-amount: manager-amount
        })
    )
)

;; Private functions

(define-private (is-guild-owner (guild-id uint) (caller principal))
    (match (get-guild guild-id)
        guild (is-eq (get owner guild) caller)
        false
    )
)

(define-private (validate-revenue-split (scholar-split uint) (guild-split uint) (manager-split uint))
    (is-eq (+ (+ scholar-split guild-split) manager-split) MAX_REVENUE_SPLIT)
)

(define-private (update-guild-treasury (guild-id uint) (amount uint))
    (let
        (
            (current-balance (get-guild-treasury guild-id))
            (new-balance (+ current-balance amount))
        )
        (ok (map-set guild-treasuries
            { guild-id: guild-id }
            { balance: new-balance }
        ))
    )
)

;; Public functions

;; Create a new gaming guild
(define-public (create-guild (name (string-ascii 50)) (metadata-url (string-ascii 256)) 
                            (scholar-split uint) (guild-split uint) (manager-split uint))
    (let
        (
            (new-guild-id (+ (var-get guild-id-nonce) u1))
        )
        (asserts! (not (var-get contract-paused)) ERR_NOT_ACTIVE)
        (asserts! (validate-revenue-split scholar-split guild-split manager-split) ERR_INVALID_SPLIT)
        
        (map-set guilds
            { guild-id: new-guild-id }
            {
                owner: tx-sender,
                name: name,
                total-scholars: u0,
                total-earnings: u0,
                total-distributed: u0,
                status: GUILD_STATUS_ACTIVE,
                created-at: stacks-block-height,
                metadata-url: metadata-url
            }
        )
        
        (map-set guild-revenue-splits
            { guild-id: new-guild-id }
            {
                scholar-split: scholar-split,
                guild-split: guild-split,
                manager-split: manager-split
            }
        )
        
        (map-set guild-treasuries
            { guild-id: new-guild-id }
            { balance: u0 }
        )
        
        (var-set guild-id-nonce new-guild-id)
        (ok new-guild-id)
    )
)

;; Update guild revenue split
(define-public (update-revenue-split (guild-id uint) (scholar-split uint) 
                                     (guild-split uint) (manager-split uint))
    (begin
        (asserts! (is-guild-owner guild-id tx-sender) ERR_UNAUTHORIZED)
        (asserts! (validate-revenue-split scholar-split guild-split manager-split) ERR_INVALID_SPLIT)
        
        (ok (map-set guild-revenue-splits
            { guild-id: guild-id }
            {
                scholar-split: scholar-split,
                guild-split: guild-split,
                manager-split: manager-split
            }
        ))
    )
)

;; Add a manager to a guild
(define-public (add-guild-manager (guild-id uint) (manager principal))
    (begin
        (asserts! (is-guild-owner guild-id tx-sender) ERR_UNAUTHORIZED)
        (asserts! (is-some (get-guild guild-id)) ERR_NOT_FOUND)
        
        (ok (map-set guild-managers
            { guild-id: guild-id, manager: manager }
            { authorized: true, earnings-accumulated: u0, earnings-claimed: u0 }
        ))
    )
)

;; Remove a manager from a guild
(define-public (remove-guild-manager (guild-id uint) (manager principal))
    (begin
        (asserts! (is-guild-owner guild-id tx-sender) ERR_UNAUTHORIZED)
        
        (ok (map-delete guild-managers { guild-id: guild-id, manager: manager }))
    )
)

;; Create a new scholar program
(define-public (create-scholarship (guild-id uint) (scholar-address principal) (duration uint))
    (let
        (
            (guild (unwrap! (get-guild guild-id) ERR_NOT_FOUND))
            (new-scholar-id (+ (var-get scholar-id-nonce) u1))
            (end-block (+ stacks-block-height duration))
        )
        (asserts! (not (var-get contract-paused)) ERR_NOT_ACTIVE)
        (asserts! (or (is-guild-owner guild-id tx-sender) 
                     (is-guild-manager guild-id tx-sender)) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status guild) GUILD_STATUS_ACTIVE) ERR_INVALID_STATUS)
        (asserts! (< (get total-scholars guild) MAX_SCHOLARS_PER_GUILD) ERR_SCHOLAR_LIMIT_REACHED)
        (asserts! (>= duration MIN_SCHOLARSHIP_DURATION) ERR_INVALID_PARAMS)
        (asserts! (is-none (get-guild-scholar guild-id scholar-address)) ERR_ALREADY_EXISTS)
        
        (map-set scholars
            { scholar-id: new-scholar-id }
            {
                guild-id: guild-id,
                scholar-address: scholar-address,
                status: SCHOLAR_STATUS_ACTIVE,
                earnings-accumulated: u0,
                earnings-claimed: u0,
                performance-score: u0,
                start-block: stacks-block-height,
                end-block: end-block,
                last-claim-block: u0
            }
        )
        
        (map-set guild-scholars
            { guild-id: guild-id, scholar-address: scholar-address }
            { scholar-id: new-scholar-id, active: true }
        )
        
        (map-set guilds
            { guild-id: guild-id }
            (merge guild { total-scholars: (+ (get total-scholars guild) u1) })
        )
        
        (var-set scholar-id-nonce new-scholar-id)
        (ok new-scholar-id)
    )
)

;; Record earnings for a scholar (called by game integrations or managers)
(define-public (record-scholar-earnings (scholar-id uint) (amount uint))
    (let
        (
            (scholar (unwrap! (get-scholar scholar-id) ERR_NOT_FOUND))
            (guild-id (get guild-id scholar))
            (guild (unwrap! (get-guild guild-id) ERR_NOT_FOUND))
            (distribution (unwrap! (calculate-earnings-distribution amount guild-id) ERR_INVALID_PARAMS))
        )
        (asserts! (not (var-get contract-paused)) ERR_NOT_ACTIVE)
        (asserts! (or (is-guild-owner guild-id tx-sender) 
                     (is-guild-manager guild-id tx-sender)) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status scholar) SCHOLAR_STATUS_ACTIVE) ERR_INVALID_STATUS)
        (asserts! (> amount u0) ERR_INVALID_PARAMS)
        
        ;; Update platform treasury
        (var-set platform-treasury (+ (var-get platform-treasury) (get platform-fee distribution)))
        
        ;; Update scholar earnings
        (map-set scholars
            { scholar-id: scholar-id }
            (merge scholar { 
                earnings-accumulated: (+ (get earnings-accumulated scholar) 
                                        (get scholar-amount distribution))
            })
        )
        
        ;; Update guild treasury
        (unwrap! (update-guild-treasury guild-id (get guild-amount distribution)) ERR_INVALID_PARAMS)
        
        ;; Update manager earnings if caller is a manager
        (if (is-guild-manager guild-id tx-sender)
            (match (get-manager-earnings guild-id tx-sender)
                manager-data
                    (map-set guild-managers
                        { guild-id: guild-id, manager: tx-sender }
                        (merge manager-data { 
                            earnings-accumulated: (+ (get earnings-accumulated manager-data) 
                                                    (get manager-amount distribution))
                        })
                    )
                false
            )
            false
        )
        
        ;; Update guild total earnings
        (map-set guilds
            { guild-id: guild-id }
            (merge guild { total-earnings: (+ (get total-earnings guild) amount) })
        )
        
        (ok true)
    )
)

;; Scholar claims their earnings
(define-public (claim-scholar-earnings (scholar-id uint))
    (let
        (
            (scholar (unwrap! (get-scholar scholar-id) ERR_NOT_FOUND))
            (claimable (- (get earnings-accumulated scholar) (get earnings-claimed scholar)))
        )
        (asserts! (is-eq tx-sender (get scholar-address scholar)) ERR_UNAUTHORIZED)
        (asserts! (> claimable u0) ERR_INSUFFICIENT_FUNDS)
        (asserts! (or (is-eq (get last-claim-block scholar) u0)
                     (>= (- stacks-block-height (get last-claim-block scholar)) CLAIM_COOLDOWN)) 
                 ERR_COOLDOWN_ACTIVE)
        
        ;; Transfer STX to scholar
        (try! (stx-transfer? claimable (as-contract tx-sender) (get scholar-address scholar)))
        
        ;; Update scholar record
        (map-set scholars
            { scholar-id: scholar-id }
            (merge scholar { 
                earnings-claimed: (get earnings-accumulated scholar),
                last-claim-block: stacks-block-height
            })
        )
        
        (ok claimable)
    )
)

;; Manager claims their earnings
(define-public (claim-manager-earnings (guild-id uint))
    (let
        (
            (manager-data (unwrap! (get-manager-earnings guild-id tx-sender) ERR_NOT_FOUND))
            (claimable (- (get earnings-accumulated manager-data) (get earnings-claimed manager-data)))
        )
        (asserts! (get authorized manager-data) ERR_UNAUTHORIZED)
        (asserts! (> claimable u0) ERR_INSUFFICIENT_FUNDS)
        
        ;; Transfer STX to manager
        (try! (stx-transfer? claimable (as-contract tx-sender) tx-sender))
        
        ;; Update manager record
        (map-set guild-managers
            { guild-id: guild-id, manager: tx-sender }
            (merge manager-data { earnings-claimed: (get earnings-accumulated manager-data) })
        )
        
        (ok claimable)
    )
)

;; Guild owner withdraws from treasury
(define-public (withdraw-guild-treasury (guild-id uint) (amount uint))
    (let
        (
            (current-balance (get-guild-treasury guild-id))
        )
        (asserts! (is-guild-owner guild-id tx-sender) ERR_UNAUTHORIZED)
        (asserts! (<= amount current-balance) ERR_INSUFFICIENT_FUNDS)
        
        ;; Transfer STX to guild owner
        (try! (stx-transfer? amount (as-contract tx-sender) tx-sender))
        
        ;; Update treasury
        (map-set guild-treasuries
            { guild-id: guild-id }
            { balance: (- current-balance amount) }
        )
        
        (ok amount)
    )
)

;; Record performance metrics
(define-public (record-performance (scholar-id uint) (period uint) (games-played uint) 
                                  (earnings-generated uint) (performance-score uint))
    (let
        (
            (scholar (unwrap! (get-scholar scholar-id) ERR_NOT_FOUND))
            (guild-id (get guild-id scholar))
        )
        (asserts! (or (is-guild-owner guild-id tx-sender) 
                     (is-guild-manager guild-id tx-sender)) ERR_UNAUTHORIZED)
        (asserts! (<= performance-score (* u100 PERFORMANCE_DECIMALS)) ERR_INVALID_PARAMS)
        
        (map-set performance-records
            { scholar-id: scholar-id, period: period }
            {
                games-played: games-played,
                earnings-generated: earnings-generated,
                performance-score: performance-score,
                recorded-at: stacks-block-height
            }
        )
        
        ;; Update scholar's overall performance score (weighted average)
        (map-set scholars
            { scholar-id: scholar-id }
            (merge scholar { performance-score: performance-score })
        )
        
        (ok true)
    )
)

;; Terminate scholarship
(define-public (terminate-scholarship (scholar-id uint))
    (let
        (
            (scholar (unwrap! (get-scholar scholar-id) ERR_NOT_FOUND))
            (guild-id (get guild-id scholar))
        )
        (asserts! (or (is-guild-owner guild-id tx-sender) 
                     (is-guild-manager guild-id tx-sender)) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status scholar) SCHOLAR_STATUS_ACTIVE) ERR_INVALID_STATUS)
        
        (map-set scholars
            { scholar-id: scholar-id }
            (merge scholar { 
                status: SCHOLAR_STATUS_TERMINATED,
                end-block: stacks-block-height
            })
        )
        
        (map-set guild-scholars
            { guild-id: guild-id, scholar-address: (get scholar-address scholar) }
            { scholar-id: scholar-id, active: false }
        )
        
        (ok true)
    )
)

;; Update guild status
(define-public (update-guild-status (guild-id uint) (new-status uint))
    (let
        (
            (guild (unwrap! (get-guild guild-id) ERR_NOT_FOUND))
        )
        (asserts! (is-guild-owner guild-id tx-sender) ERR_UNAUTHORIZED)
        (asserts! (or (is-eq new-status GUILD_STATUS_ACTIVE)
                     (or (is-eq new-status GUILD_STATUS_INACTIVE)
                         (is-eq new-status GUILD_STATUS_SUSPENDED))) ERR_INVALID_PARAMS)
        
        (ok (map-set guilds
            { guild-id: guild-id }
            (merge guild { status: new-status })
        ))
    )
)

;; Deposit STX into contract for earnings distribution
(define-public (deposit-earnings (amount uint))
    (begin
        (asserts! (> amount u0) ERR_INVALID_PARAMS)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (ok true)
    )
)

;; Admin: Toggle contract pause state
(define-public (toggle-contract-pause)
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (ok (var-set contract-paused (not (var-get contract-paused))))
    )
)

;; Admin: Update platform fee
(define-public (update-platform-fee (new-fee-bps uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (<= new-fee-bps u1000) ERR_INVALID_PARAMS) ;; Max 10%
        (ok (var-set platform-fee-bps new-fee-bps))
    )
)

;; Admin: Withdraw platform fees
(define-public (withdraw-platform-fees (amount uint))
    (let
        (
            (current-balance (var-get platform-treasury))
        )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (<= amount current-balance) ERR_INSUFFICIENT_FUNDS)
        
        (try! (stx-transfer? amount (as-contract tx-sender) CONTRACT_OWNER))
        (var-set platform-treasury (- current-balance amount))
        (ok amount)
    )
)