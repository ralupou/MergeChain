;; title: MergeChain
;; version: 1.0.0
;; summary: M&A approval protocol with supermajority thresholds and escrow-locked execution
;; description: This contract manages corporate merger and acquisition proposals with
;; configurable supermajority voting thresholds, escrow-locked funds, and time-based execution

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-PROPOSAL-EXPIRED (err u102))
(define-constant ERR-PROPOSAL-ALREADY-EXECUTED (err u103))
(define-constant ERR-PROPOSAL-NOT-APPROVED (err u104))
(define-constant ERR-ALREADY-VOTED (err u105))
(define-constant ERR-NOT-SHAREHOLDER (err u106))
(define-constant ERR-INSUFFICIENT-VOTES (err u107))
(define-constant ERR-VOTING-CLOSED (err u108))
(define-constant ERR-INVALID-THRESHOLD (err u109))
(define-constant ERR-ESCROW-FAILED (err u110))
(define-constant ERR-INVALID-AMOUNT (err u111))
(define-constant ERR-PROPOSAL-STILL-ACTIVE (err u112))

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-SUPERMAJORITY-THRESHOLD u6700) ;; 67% in basis points (out of 10000)
(define-constant MAX-VOTING-PERIOD u4320) ;; Maximum voting period in blocks (~30 days)
(define-constant MIN-VOTING-PERIOD u144) ;; Minimum voting period (~1 day)

;; Data Variables
(define-data-var proposal-nonce uint u0)
(define-data-var total-shares uint u10000) ;; Total voting shares
(define-data-var governance-fee uint u100) ;; Fee in microSTX for proposal creation

;; Data Maps

;; Shareholder registry with voting power
(define-map shareholders
    principal
    {
        shares: uint,
        is-active: bool
    }
)

;; M&A Proposals
(define-map proposals
    uint ;; proposal-id
    {
        proposer: principal,
        target-company: (string-ascii 256),
        deal-value: uint,
        description: (string-utf8 1024),
        escrow-amount: uint,
        approval-threshold: uint, ;; in basis points (e.g., 6700 = 67%)
        votes-for: uint,
        votes-against: uint,
        start-block: uint,
        end-block: uint,
        executed: bool,
        approved: bool,
        escrow-locked: bool
    }
)

;; Track votes per proposal per shareholder
(define-map votes
    {proposal-id: uint, voter: principal}
    {
        vote-for: bool,
        vote-weight: uint,
        block-height: uint
    }
)

;; Escrow holdings for proposals
(define-map escrow
    uint ;; proposal-id
    {
        amount: uint,
        released: bool
    }
)

;; Private Functions

(define-private (calculate-vote-percentage (votes-for uint) (total-votes uint))
    (if (is-eq total-votes u0)
        u0
        (/ (* votes-for u10000) total-votes)
    )
)

(define-private (is-proposal-approved (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) false))
        (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
        (vote-percentage (calculate-vote-percentage (get votes-for proposal) total-votes))
    )
        (and
            (>= vote-percentage (get approval-threshold proposal))
            (> total-votes u0)
        )
    )
)

;; Read-Only Functions

(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

(define-read-only (get-shareholder (address principal))
    (ok (map-get? shareholders address))
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
    (ok (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

(define-read-only (get-escrow (proposal-id uint))
    (ok (map-get? escrow proposal-id))
)

(define-read-only (get-total-shares)
    (ok (var-get total-shares))
)

(define-read-only (get-proposal-status (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (current-block stacks-block-height)
    )
        (ok {
            is-active: (and
                (>= current-block (get start-block proposal))
                (<= current-block (get end-block proposal))
                (not (get executed proposal))
            ),
            is-approved: (is-proposal-approved proposal-id),
            is-executed: (get executed proposal),
            votes-for: (get votes-for proposal),
            votes-against: (get votes-against proposal),
            total-votes: (+ (get votes-for proposal) (get votes-against proposal))
        })
    )
)

(define-read-only (calculate-voting-power (shareholder principal))
    (let (
        (holder-info (unwrap! (map-get? shareholders shareholder) (ok u0)))
    )
        (if (get is-active holder-info)
            (ok (get shares holder-info))
            (ok u0)
        )
    )
)

;; Public Functions

;; Initialize shareholders (only contract owner)
(define-public (add-shareholder (shareholder principal) (shares uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> shares u0) ERR-INVALID-AMOUNT)
        (ok (map-set shareholders shareholder {
            shares: shares,
            is-active: true
        }))
    )
)

;; Update shareholder status
(define-public (update-shareholder-status (shareholder principal) (is-active bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (let (
            (holder (unwrap! (map-get? shareholders shareholder) ERR-NOT-SHAREHOLDER))
        )
            (ok (map-set shareholders shareholder {
                shares: (get shares holder),
                is-active: is-active
            }))
        )
    )
)

;; Create M&A proposal with escrow
(define-public (create-proposal
    (target-company (string-ascii 256))
    (deal-value uint)
    (description (string-utf8 1024))
    (escrow-amount uint)
    (approval-threshold uint)
    (voting-period uint)
)
    (let (
        (proposal-id (var-get proposal-nonce))
        (holder (unwrap! (map-get? shareholders tx-sender) ERR-NOT-SHAREHOLDER))
    )
        ;; Validate inputs
        (asserts! (get is-active holder) ERR-NOT-AUTHORIZED)
        (asserts! (>= approval-threshold MIN-SUPERMAJORITY-THRESHOLD) ERR-INVALID-THRESHOLD)
        (asserts! (<= approval-threshold u10000) ERR-INVALID-THRESHOLD)
        (asserts! (>= voting-period MIN-VOTING-PERIOD) ERR-INVALID-THRESHOLD)
        (asserts! (<= voting-period MAX-VOTING-PERIOD) ERR-INVALID-THRESHOLD)
        (asserts! (> deal-value u0) ERR-INVALID-AMOUNT)
        (asserts! (> escrow-amount u0) ERR-INVALID-AMOUNT)

        ;; Transfer escrow to contract
        (try! (stx-transfer? escrow-amount tx-sender (as-contract tx-sender)))

        ;; Create proposal
        (map-set proposals proposal-id {
            proposer: tx-sender,
            target-company: target-company,
            deal-value: deal-value,
            description: description,
            escrow-amount: escrow-amount,
            approval-threshold: approval-threshold,
            votes-for: u0,
            votes-against: u0,
            start-block: stacks-block-height,
            end-block: (+ stacks-block-height voting-period),
            executed: false,
            approved: false,
            escrow-locked: true
        })

        ;; Lock escrow
        (map-set escrow proposal-id {
            amount: escrow-amount,
            released: false
        })

        ;; Increment nonce
        (var-set proposal-nonce (+ proposal-id u1))

        (ok proposal-id)
    )
)

;; Cast vote on proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (holder (unwrap! (map-get? shareholders tx-sender) ERR-NOT-SHAREHOLDER))
        (current-block stacks-block-height)
    )
        ;; Validate voter and timing
        (asserts! (get is-active holder) ERR-NOT-AUTHORIZED)
        (asserts! (>= current-block (get start-block proposal)) ERR-VOTING-CLOSED)
        (asserts! (<= current-block (get end-block proposal)) ERR-VOTING-CLOSED)
        (asserts! (not (get executed proposal)) ERR-PROPOSAL-ALREADY-EXECUTED)
        (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: tx-sender})) ERR-ALREADY-VOTED)

        (let (
            (vote-weight (get shares holder))
        )
            ;; Record vote
            (map-set votes {proposal-id: proposal-id, voter: tx-sender} {
                vote-for: vote-for,
                vote-weight: vote-weight,
                block-height: current-block
            })

            ;; Update proposal vote tallies
            (map-set proposals proposal-id
                (merge proposal {
                    votes-for: (if vote-for
                        (+ (get votes-for proposal) vote-weight)
                        (get votes-for proposal)
                    ),
                    votes-against: (if vote-for
                        (get votes-against proposal)
                        (+ (get votes-against proposal) vote-weight)
                    )
                })
            )

            (ok true)
        )
    )
)

;; Execute approved proposal
(define-public (execute-proposal (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (escrow-data (unwrap! (map-get? escrow proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (current-block stacks-block-height)
    )
        ;; Validate execution conditions
        (asserts! (> current-block (get end-block proposal)) ERR-PROPOSAL-STILL-ACTIVE)
        (asserts! (not (get executed proposal)) ERR-PROPOSAL-ALREADY-EXECUTED)
        (asserts! (is-proposal-approved proposal-id) ERR-PROPOSAL-NOT-APPROVED)
        (asserts! (not (get released escrow-data)) ERR-PROPOSAL-ALREADY-EXECUTED)

        ;; Mark as executed and approved
        (map-set proposals proposal-id (merge proposal {
            executed: true,
            approved: true
        }))

        ;; Release escrow to proposer
        (try! (as-contract (stx-transfer? (get amount escrow-data) tx-sender (get proposer proposal))))

        (map-set escrow proposal-id (merge escrow-data {
            released: true
        }))

        (ok true)
    )
)

;; Reject and refund escrow
(define-public (reject-proposal (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (escrow-data (unwrap! (map-get? escrow proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (current-block stacks-block-height)
    )
        ;; Validate rejection conditions
        (asserts! (> current-block (get end-block proposal)) ERR-PROPOSAL-STILL-ACTIVE)
        (asserts! (not (get executed proposal)) ERR-PROPOSAL-ALREADY-EXECUTED)
        (asserts! (not (is-proposal-approved proposal-id)) ERR-PROPOSAL-NOT-APPROVED)
        (asserts! (not (get released escrow-data)) ERR-PROPOSAL-ALREADY-EXECUTED)

        ;; Mark as executed but not approved
        (map-set proposals proposal-id (merge proposal {
            executed: true,
            approved: false
        }))

        ;; Refund escrow to proposer
        (try! (as-contract (stx-transfer? (get amount escrow-data) tx-sender (get proposer proposal))))

        (map-set escrow proposal-id (merge escrow-data {
            released: true
        }))

        (ok true)
    )
)

;; Emergency withdrawal by contract owner (only for stuck funds)
(define-public (emergency-withdraw (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (escrow-data (unwrap! (map-get? escrow proposal-id) ERR-PROPOSAL-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (get executed proposal) ERR-PROPOSAL-STILL-ACTIVE)

        (try! (as-contract (stx-transfer? (get amount escrow-data) tx-sender CONTRACT-OWNER)))

        (ok true)
    )
)
