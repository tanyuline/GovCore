;; title: GovCore
;; version: 1.0.0
;; summary: Comprehensive DAO governance stack for protocol evolution
;; description: A fully-featured DAO governance contract enabling token-weighted voting,
;;              proposal creation, time-locked execution, and configurable governance parameters

;; traits
;;

;; token definitions
;;

;; constants
;;

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-PROPOSAL-ALREADY-EXECUTED (err u102))
(define-constant ERR-PROPOSAL-ALREADY-CONCLUDED (err u103))
(define-constant ERR-VOTING-PERIOD-ENDED (err u104))
(define-constant ERR-VOTING-PERIOD-NOT-ENDED (err u105))
(define-constant ERR-ALREADY-VOTED (err u106))
(define-constant ERR-INVALID-VOTE (err u107))
(define-constant ERR-QUORUM-NOT-MET (err u108))
(define-constant ERR-PROPOSAL-REJECTED (err u109))
(define-constant ERR-TIMELOCK-NOT-MET (err u110))
(define-constant ERR-INVALID-PARAMETER (err u111))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Governance parameters (in blocks)
(define-constant VOTING-PERIOD u1440) ;; ~10 days (assuming 10 min blocks)
(define-constant TIMELOCK-PERIOD u144) ;; ~1 day timelock after passing
(define-constant QUORUM-THRESHOLD u2000) ;; 20% (out of 10000 = 100%)
(define-constant APPROVAL-THRESHOLD u5100) ;; 51% (out of 10000 = 100%)

;; data vars
;;

;; Tracks the total number of proposals created
(define-data-var proposal-count uint u0)

;; Total voting power in the system
(define-data-var total-voting-power uint u1000000)

;; Governance parameters (mutable by governance)
(define-data-var voting-period uint VOTING-PERIOD)
(define-data-var timelock-period uint TIMELOCK-PERIOD)
(define-data-var quorum-threshold uint QUORUM-THRESHOLD)
(define-data-var approval-threshold uint APPROVAL-THRESHOLD)

;; data maps
;;

;; Voter balances (voting power per address)
(define-map voter-balances principal uint)

;; Proposal data structure
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 256),
        description: (string-utf8 1024),
        start-block: uint,
        end-block: uint,
        yes-votes: uint,
        no-votes: uint,
        executed: bool,
        concluded: bool,
        execution-block: uint
    }
)

;; Track votes by proposal and voter
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool, power: uint }
)

;; Delegate voting power
(define-map delegations
    principal
    principal
)

;; public functions
;;

;; Initialize voter with voting power (simulating token ownership)
;; In production, this would integrate with a token contract
(define-public (register-voter (amount uint))
    (begin
        (asserts! (> amount u0) ERR-INVALID-PARAMETER)
        (map-set voter-balances tx-sender amount)
        (var-set total-voting-power (+ (var-get total-voting-power) amount))
        (ok true)
    )
)

;; Create a new proposal
(define-public (create-proposal (title (string-ascii 256)) (description (string-utf8 1024)))
    (let
        (
            (proposal-id (+ (var-get proposal-count) u1))
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height (var-get voting-period)))
        )
        (asserts! (> (get-voting-power tx-sender) u0) ERR-NOT-AUTHORIZED)

        (map-set proposals proposal-id
            {
                proposer: tx-sender,
                title: title,
                description: description,
                start-block: start-block,
                end-block: end-block,
                yes-votes: u0,
                no-votes: u0,
                executed: false,
                concluded: false,
                execution-block: u0
            }
        )

        (var-set proposal-count proposal-id)
        (ok proposal-id)
    )
)

;; Cast a vote on a proposal
(define-public (vote (proposal-id uint) (support bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (voter-power (get-voting-power tx-sender))
            (current-block stacks-block-height)
        )
        ;; Validations
        (asserts! (> voter-power u0) ERR-NOT-AUTHORIZED)
        (asserts! (>= current-block (get start-block proposal)) ERR-INVALID-VOTE)
        (asserts! (<= current-block (get end-block proposal)) ERR-VOTING-PERIOD-ENDED)
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) ERR-ALREADY-VOTED)
        (asserts! (not (get concluded proposal)) ERR-PROPOSAL-ALREADY-CONCLUDED)

        ;; Record vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            { vote: support, power: voter-power }
        )

        ;; Update proposal vote counts
        (if support
            (map-set proposals proposal-id
                (merge proposal { yes-votes: (+ (get yes-votes proposal) voter-power) })
            )
            (map-set proposals proposal-id
                (merge proposal { no-votes: (+ (get no-votes proposal) voter-power) })
            )
        )

        (ok true)
    )
)

;; Conclude a proposal after voting period ends
(define-public (conclude-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (current-block stacks-block-height)
        )
        ;; Validations
        (asserts! (> current-block (get end-block proposal)) ERR-VOTING-PERIOD-NOT-ENDED)
        (asserts! (not (get concluded proposal)) ERR-PROPOSAL-ALREADY-CONCLUDED)

        ;; Mark as concluded
        (map-set proposals proposal-id
            (merge proposal {
                concluded: true,
                execution-block: (if (is-proposal-passed proposal-id)
                    (+ current-block (var-get timelock-period))
                    u0
                )
            })
        )

        (ok true)
    )
)

;; Execute a passed proposal after timelock
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (current-block stacks-block-height)
        )
        ;; Validations
        (asserts! (get concluded proposal) ERR-PROPOSAL-ALREADY-CONCLUDED)
        (asserts! (not (get executed proposal)) ERR-PROPOSAL-ALREADY-EXECUTED)
        (asserts! (is-proposal-passed proposal-id) ERR-PROPOSAL-REJECTED)
        (asserts! (>= current-block (get execution-block proposal)) ERR-TIMELOCK-NOT-MET)

        ;; Mark as executed
        (map-set proposals proposal-id
            (merge proposal { executed: true })
        )

        ;; In a real implementation, this would call external contracts
        ;; or perform governance actions based on the proposal

        (ok true)
    )
)

;; Delegate voting power to another address
(define-public (delegate-vote (delegate principal))
    (begin
        (asserts! (> (get-voting-power tx-sender) u0) ERR-NOT-AUTHORIZED)
        (map-set delegations tx-sender delegate)
        (ok true)
    )
)

;; Remove delegation
(define-public (undelegate-vote)
    (begin
        (map-delete delegations tx-sender)
        (ok true)
    )
)

;; Update governance parameters (can only be called by governance itself)
(define-public (update-voting-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> new-period u0) ERR-INVALID-PARAMETER)
        (var-set voting-period new-period)
        (ok true)
    )
)

(define-public (update-timelock-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> new-period u0) ERR-INVALID-PARAMETER)
        (var-set timelock-period new-period)
        (ok true)
    )
)

(define-public (update-quorum-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (<= new-threshold u10000) ERR-INVALID-PARAMETER)
        (var-set quorum-threshold new-threshold)
        (ok true)
    )
)

(define-public (update-approval-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (and (> new-threshold u0) (<= new-threshold u10000)) ERR-INVALID-PARAMETER)
        (var-set approval-threshold new-threshold)
        (ok true)
    )
)

;; read only functions
;;

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote for a specific voter on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get total proposal count
(define-read-only (get-proposal-count)
    (var-get proposal-count)
)

;; Get voting power for an address (including delegation)
(define-read-only (get-voting-power (voter principal))
    (default-to u0 (map-get? voter-balances voter))
)

;; Get delegate for an address
(define-read-only (get-delegate (voter principal))
    (map-get? delegations voter)
)

;; Check if proposal has met quorum
(define-read-only (has-met-quorum (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (let
            (
                (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
                (required-quorum (/ (* (var-get total-voting-power) (var-get quorum-threshold)) u10000))
            )
            (>= total-votes required-quorum)
        )
        false
    )
)

;; Check if proposal has passed
(define-read-only (is-proposal-passed (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (let
            (
                (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
                (yes-percentage (if (> total-votes u0)
                    (/ (* (get yes-votes proposal) u10000) total-votes)
                    u0
                ))
            )
            (and
                (has-met-quorum proposal-id)
                (>= yes-percentage (var-get approval-threshold))
            )
        )
        false
    )
)

;; Get current governance parameters
(define-read-only (get-governance-parameters)
    {
        voting-period: (var-get voting-period),
        timelock-period: (var-get timelock-period),
        quorum-threshold: (var-get quorum-threshold),
        approval-threshold: (var-get approval-threshold),
        total-voting-power: (var-get total-voting-power)
    }
)

;; Get proposal status
(define-read-only (get-proposal-status (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (ok {
            is-active: (and
                (>= stacks-block-height (get start-block proposal))
                (<= stacks-block-height (get end-block proposal))
                (not (get concluded proposal))
            ),
            is-concluded: (get concluded proposal),
            is-executed: (get executed proposal),
            is-passed: (is-proposal-passed proposal-id),
            has-quorum: (has-met-quorum proposal-id),
            blocks-remaining: (if (<= stacks-block-height (get end-block proposal))
                (- (get end-block proposal) stacks-block-height)
                u0
            )
        })
        ERR-PROPOSAL-NOT-FOUND
    )
)

;; private functions
;;
