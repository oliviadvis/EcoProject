
;; title: EcoProject
;; version: 1.0.0
;; summary: Environmental democracy platform for conservation funding and green initiative selection
;; description: A decentralized platform that enables communities to propose, vote on, and fund environmental conservation projects

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INSUFFICIENT_FUNDS (err u103))
(define-constant ERR_VOTING_CLOSED (err u104))
(define-constant ERR_VOTING_OPEN (err u105))
(define-constant ERR_ALREADY_VOTED (err u106))
(define-constant ERR_INVALID_AMOUNT (err u107))

;; Voting periods (in blocks)
(define-constant VOTING_PERIOD u1008) ;; ~1 week assuming 10 min blocks
(define-constant MIN_FUNDING_GOAL u1000000) ;; 1 STX minimum

;; data vars
(define-data-var next-proposal-id uint u1)
(define-data-var platform-fee-rate uint u250) ;; 2.5% in basis points (250/10000)

;; data maps

;; Proposal structure
(define-map proposals
  uint ;; proposal-id
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    proposer: principal,
    funding-goal: uint,
    current-funding: uint,
    votes-for: uint,
    votes-against: uint,
    voting-end-block: uint,
    status: (string-ascii 20), ;; "active", "funded", "rejected", "completed"
    category: (string-ascii 50) ;; "reforestation", "cleanup", "renewable", "conservation", etc.
  }
)

;; Track user votes to prevent double voting
(define-map user-votes
  {proposal-id: uint, voter: principal}
  {vote: bool, amount: uint} ;; true = for, false = against, amount = STX committed
)

;; Track funding contributions
(define-map contributions
  {proposal-id: uint, contributor: principal}
  uint ;; amount contributed
)

;; Track proposal funding deadlines
(define-map funding-deadlines
  uint ;; proposal-id
  uint ;; deadline block
)

;; public functions

;; Create a new environmental proposal
(define-public (create-proposal
  (title (string-ascii 100))
  (description (string-ascii 500))
  (funding-goal uint)
  (category (string-ascii 50)))
  (let ((proposal-id (var-get next-proposal-id)))
    (asserts! (>= funding-goal MIN_FUNDING_GOAL) ERR_INVALID_AMOUNT)
    (asserts! (> (len title) u0) ERR_INVALID_AMOUNT)
    (asserts! (> (len description) u0) ERR_INVALID_AMOUNT)

    ;; Create the proposal
    (map-set proposals proposal-id
      {
        title: title,
        description: description,
        proposer: tx-sender,
        funding-goal: funding-goal,
        current-funding: u0,
        votes-for: u0,
        votes-against: u0,
        voting-end-block: (+ block-height VOTING_PERIOD),
        status: "active",
        category: category
      })

    ;; Set funding deadline (voting period + additional time for funding)
    (map-set funding-deadlines proposal-id (+ block-height (* VOTING_PERIOD u2)))

    ;; Increment next proposal ID
    (var-set next-proposal-id (+ proposal-id u1))

    (ok proposal-id)))

;; Vote on a proposal with STX commitment
(define-public (vote-on-proposal (proposal-id uint) (vote bool) (stx-amount uint))
  (let ((proposal (unwrap! (map-get? proposals proposal-id) ERR_NOT_FOUND))
        (existing-vote (map-get? user-votes {proposal-id: proposal-id, voter: tx-sender})))

    ;; Check if voting is still open
    (asserts! (<= block-height (get voting-end-block proposal)) ERR_VOTING_CLOSED)
    (asserts! (is-eq (get status proposal) "active") ERR_VOTING_CLOSED)
    (asserts! (is-none existing-vote) ERR_ALREADY_VOTED)
    (asserts! (> stx-amount u0) ERR_INVALID_AMOUNT)

    ;; Record the vote
    (map-set user-votes
      {proposal-id: proposal-id, voter: tx-sender}
      {vote: vote, amount: stx-amount})

    ;; Update vote counts based on STX weight
    (if vote
      (map-set proposals proposal-id
        (merge proposal {votes-for: (+ (get votes-for proposal) stx-amount)}))
      (map-set proposals proposal-id
        (merge proposal {votes-against: (+ (get votes-against proposal) stx-amount)})))

    (ok true)))

;; Fund a proposal that has passed voting
(define-public (fund-proposal (proposal-id uint) (amount uint))
  (let ((proposal (unwrap! (map-get? proposals proposal-id) ERR_NOT_FOUND))
        (funding-deadline (unwrap! (map-get? funding-deadlines proposal-id) ERR_NOT_FOUND))
        (existing-contribution (default-to u0 (map-get? contributions {proposal-id: proposal-id, contributor: tx-sender}))))

    ;; Check if proposal won the vote
    (asserts! (> (get votes-for proposal) (get votes-against proposal)) ERR_VOTING_CLOSED)
    (asserts! (<= block-height funding-deadline) ERR_VOTING_CLOSED)
    (asserts! (is-eq (get status proposal) "active") ERR_VOTING_CLOSED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)

    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

    ;; Update contribution tracking
    (map-set contributions
      {proposal-id: proposal-id, contributor: tx-sender}
      (+ existing-contribution amount))

    ;; Update proposal funding
    (let ((new-funding (+ (get current-funding proposal) amount)))
      (map-set proposals proposal-id
        (merge proposal {current-funding: new-funding}))

      ;; Check if funding goal is reached
      (if (>= new-funding (get funding-goal proposal))
        (begin
          (map-set proposals proposal-id
            (merge proposal {status: "funded"}))
          (ok "proposal-fully-funded"))
        (ok "contribution-recorded")))))

;; Release funds to proposal creator (only when fully funded)
(define-public (release-funds (proposal-id uint))
  (let ((proposal (unwrap! (map-get? proposals proposal-id) ERR_NOT_FOUND)))

    ;; Only proposer can release funds
    (asserts! (is-eq tx-sender (get proposer proposal)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status proposal) "funded") ERR_VOTING_CLOSED)
    (asserts! (>= (get current-funding proposal) (get funding-goal proposal)) ERR_INSUFFICIENT_FUNDS)

    ;; Calculate platform fee
    (let ((total-funding (get current-funding proposal))
          (platform-fee (/ (* total-funding (var-get platform-fee-rate)) u10000))
          (payout-amount (- total-funding platform-fee)))

      ;; Transfer funds to proposer
      (try! (as-contract (stx-transfer? payout-amount tx-sender (get proposer proposal))))

      ;; Transfer platform fee to contract owner
      (try! (as-contract (stx-transfer? platform-fee tx-sender CONTRACT_OWNER)))

      ;; Mark as completed
      (map-set proposals proposal-id
        (merge proposal {status: "completed"}))

      (ok payout-amount))))

;; Emergency function to reject a proposal (contract owner only)
(define-public (reject-proposal (proposal-id uint))
  (let ((proposal (unwrap! (map-get? proposals proposal-id) ERR_NOT_FOUND)))
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (not (is-eq (get status proposal) "completed")) ERR_VOTING_CLOSED)

    (map-set proposals proposal-id
      (merge proposal {status: "rejected"}))

    (ok true)))

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id))

;; Get user's vote on a proposal
(define-read-only (get-user-vote (proposal-id uint) (voter principal))
  (map-get? user-votes {proposal-id: proposal-id, voter: voter}))

;; Get user's contribution to a proposal
(define-read-only (get-user-contribution (proposal-id uint) (contributor principal))
  (map-get? contributions {proposal-id: proposal-id, contributor: contributor}))

;; Get current proposal ID
(define-read-only (get-current-proposal-id)
  (var-get next-proposal-id))

;; Check if proposal voting is still open
(define-read-only (is-voting-open (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (and
              (<= block-height (get voting-end-block proposal))
              (is-eq (get status proposal) "active"))
    false))

;; Get proposal vote results
(define-read-only (get-vote-results (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (some {
      votes-for: (get votes-for proposal),
      votes-against: (get votes-against proposal),
      total-votes: (+ (get votes-for proposal) (get votes-against proposal)),
      winner: (if (> (get votes-for proposal) (get votes-against proposal)) "for" "against")
    })
    none))

;; Get funding progress
(define-read-only (get-funding-progress (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (some {
      current-funding: (get current-funding proposal),
      funding-goal: (get funding-goal proposal),
      percentage: (if (> (get funding-goal proposal) u0)
                    (/ (* (get current-funding proposal) u100) (get funding-goal proposal))
                    u0)
    })
    none))

;; Get platform fee rate
(define-read-only (get-platform-fee-rate)
  (var-get platform-fee-rate))

;; private functions

;; Helper to check if a proposal exists
(define-private (proposal-exists (proposal-id uint))
  (is-some (map-get? proposals proposal-id)))
