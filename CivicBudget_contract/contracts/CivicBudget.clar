;; title: CivicBudget
;; version: 1.0.0
;; summary: Participatory democracy contract for local spending priorities
;; description: Enables community budget voting, project funding allocation, and transparent treasury management

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-voting-closed (err u104))
(define-constant err-voting-open (err u105))
(define-constant err-insufficient-funds (err u106))
(define-constant err-already-voted (err u107))
(define-constant err-invalid-amount (err u108))
(define-constant err-project-not-approved (err u109))
(define-constant err-project-already-funded (err u110))

;; data vars
;;
(define-data-var proposal-counter uint u0)
(define-data-var treasury-balance uint u0)
(define-data-var voting-period uint u1008) ;; ~1 week in blocks (assuming 10 min blocks)
(define-data-var quorum-percentage uint u20) ;; 20% quorum required

;; data maps
;;

;; Proposal structure
(define-map proposals
    uint
    {
        title: (string-ascii 100),
        description: (string-ascii 500),
        amount: uint,
        recipient: principal,
        proposer: principal,
        votes-for: uint,
        votes-against: uint,
        start-height: uint,
        end-height: uint,
        executed: bool,
        approved: bool
    }
)

;; Track who voted on which proposal
(define-map votes
    {proposal-id: uint, voter: principal}
    {vote: bool} ;; true = for, false = against
)

;; Track voting power (could be based on stake, citizenship proof, etc.)
(define-map voting-power
    principal
    uint
)

;; Track total voting power for quorum calculation
(define-data-var total-voting-power uint u0)

;; Treasury contributions tracking
(define-map contributions
    principal
    uint
)

;; public functions
;;

;; Initialize voting power for a citizen (owner only)
(define-public (register-voter (voter principal) (power uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> power u0) err-invalid-amount)
        (match (map-get? voting-power voter)
            existing-power
                ;; Update existing voter
                (begin
                    (var-set total-voting-power (+ (- (var-get total-voting-power) existing-power) power))
                    (ok (map-set voting-power voter power))
                )
            ;; New voter
            (begin
                (var-set total-voting-power (+ (var-get total-voting-power) power))
                (ok (map-set voting-power voter power))
            )
        )
    )
)

;; Contribute to treasury
(define-public (contribute-to-treasury (amount uint))
    (begin
        (asserts! (> amount u0) err-invalid-amount)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set treasury-balance (+ (var-get treasury-balance) amount))
        (match (map-get? contributions tx-sender)
            existing-contribution
                (ok (map-set contributions tx-sender (+ existing-contribution amount)))
            (ok (map-insert contributions tx-sender amount))
        )
    )
)

;; Create a new budget proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (amount uint)
    (recipient principal))
    (let
        (
            (proposal-id (+ (var-get proposal-counter) u1))
            (start-height stacks-block-height)
            (end-height (+ stacks-block-height (var-get voting-period)))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (<= amount (var-get treasury-balance)) err-insufficient-funds)

        (map-set proposals proposal-id
            {
                title: title,
                description: description,
                amount: amount,
                recipient: recipient,
                proposer: tx-sender,
                votes-for: u0,
                votes-against: u0,
                start-height: start-height,
                end-height: end-height,
                executed: false,
                approved: false
            }
        )
        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (voter-power (unwrap! (map-get? voting-power tx-sender) err-unauthorized))
            (vote-key {proposal-id: proposal-id, voter: tx-sender})
        )
        ;; Check voting is still open
        (asserts! (< stacks-block-height (get end-height proposal)) err-voting-closed)
        (asserts! (>= stacks-block-height (get start-height proposal)) err-voting-closed)

        ;; Check hasn't already voted
        (asserts! (is-none (map-get? votes vote-key)) err-already-voted)

        ;; Record vote
        (map-set votes vote-key {vote: vote-for})

        ;; Update proposal vote counts
        (if vote-for
            (map-set proposals proposal-id
                (merge proposal {votes-for: (+ (get votes-for proposal) voter-power)})
            )
            (map-set proposals proposal-id
                (merge proposal {votes-against: (+ (get votes-against proposal) voter-power)})
            )
        )
        (ok true)
    )
)

;; Finalize voting and determine if proposal passed
(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            (quorum-threshold (/ (* (var-get total-voting-power) (var-get quorum-percentage)) u100))
        )
        ;; Check voting has ended
        (asserts! (>= stacks-block-height (get end-height proposal)) err-voting-open)

        ;; Check not already executed
        (asserts! (not (get executed proposal)) err-project-already-funded)

        ;; Check quorum met and majority voted for
        (let
            (
                (quorum-met (>= total-votes quorum-threshold))
                (majority-for (> (get votes-for proposal) (get votes-against proposal)))
                (approved (and quorum-met majority-for))
            )
            (map-set proposals proposal-id
                (merge proposal {approved: approved})
            )
            (ok approved)
        )
    )
)

;; Execute approved proposal and transfer funds
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        )
        ;; Verify proposal is approved
        (asserts! (get approved proposal) err-project-not-approved)

        ;; Verify not already executed
        (asserts! (not (get executed proposal)) err-project-already-funded)

        ;; Verify voting has ended
        (asserts! (>= stacks-block-height (get end-height proposal)) err-voting-open)

        ;; Verify sufficient treasury balance
        (asserts! (>= (var-get treasury-balance) (get amount proposal)) err-insufficient-funds)

        ;; Transfer funds
        (try! (as-contract (stx-transfer? (get amount proposal) tx-sender (get recipient proposal))))

        ;; Update treasury balance
        (var-set treasury-balance (- (var-get treasury-balance) (get amount proposal)))

        ;; Mark as executed
        (map-set proposals proposal-id
            (merge proposal {executed: true})
        )

        (ok true)
    )
)

;; Update voting period (owner only)
(define-public (set-voting-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> new-period u0) err-invalid-amount)
        (ok (var-set voting-period new-period))
    )
)

;; Update quorum percentage (owner only)
(define-public (set-quorum-percentage (new-quorum uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-quorum u100) err-invalid-amount)
        (ok (var-set quorum-percentage new-quorum))
    )
)

;; read only functions
;;

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

;; Get voter's power
(define-read-only (get-voting-power (voter principal))
    (ok (map-get? voting-power voter))
)

;; Check if address has voted on proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
    (ok (is-some (map-get? votes {proposal-id: proposal-id, voter: voter})))
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (ok (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
    (ok (var-get treasury-balance))
)

;; Get total voting power
(define-read-only (get-total-voting-power)
    (ok (var-get total-voting-power))
)

;; Get current proposal counter
(define-read-only (get-proposal-counter)
    (ok (var-get proposal-counter))
)

;; Get voting period
(define-read-only (get-voting-period)
    (ok (var-get voting-period))
)

;; Get quorum percentage
(define-read-only (get-quorum-percentage)
    (ok (var-get quorum-percentage))
)

;; Get contribution amount for an address
(define-read-only (get-contribution (contributor principal))
    (ok (map-get? contributions contributor))
)

;; Get proposal status
(define-read-only (get-proposal-status (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
            (ok {
                is-active: (and
                    (>= stacks-block-height (get start-height proposal))
                    (< stacks-block-height (get end-height proposal))
                ),
                is-approved: (get approved proposal),
                is-executed: (get executed proposal),
                votes-for: (get votes-for proposal),
                votes-against: (get votes-against proposal)
            })
        err-not-found
    )
)

;; private functions
;;
