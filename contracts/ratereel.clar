;; RateReel - Decentralized Film Review DAO
;; A verified community platform for authentic movie critiques

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-already-member (err u102))
(define-constant err-insufficient-stake (err u103))
(define-constant err-invalid-rating (err u104))
(define-constant err-review-not-found (err u105))
(define-constant err-already-voted (err u106))
(define-constant err-proposal-not-found (err u107))
(define-constant err-voting-closed (err u108))
(define-constant err-voting-active (err u109))
(define-constant err-member-suspended (err u110))
(define-constant err-insufficient-reputation (err u111))
(define-constant err-invalid-proposal-type (err u112))
(define-constant err-cannot-vote-own-review (err u113))

;; Data Variables
(define-data-var minimum-stake uint u1000000) ;; 1 STX in microSTX
(define-data-var member-count uint u0)
(define-data-var review-count uint u0)
(define-data-var proposal-count uint u0)
(define-data-var voting-period uint u1440) ;; ~10 days in blocks
(define-data-var min-reputation-to-propose uint u50)
(define-data-var upvote-reputation-gain uint u5)
(define-data-var downvote-reputation-loss uint u3)

;; Data Maps
(define-map members
  principal
  {
    stake: uint,
    reputation: uint,
    total-reviews: uint,
    joined-at: uint,
    is-suspended: bool,
    suspension-end: uint
  }
)

(define-map reviews
  uint
  {
    reviewer: principal,
    film-title: (string-ascii 100),
    film-year: uint,
    film-genre: (string-ascii 50),
    film-director: (string-ascii 100),
    rating: uint,
    critique: (string-utf8 500),
    upvotes: uint,
    downvotes: uint,
    net-score: int,
    submitted-at: uint,
    is-removed: bool
  }
)

(define-map review-votes
  { review-id: uint, voter: principal }
  { vote-type: bool } ;; true for upvote, false for downvote
)

(define-map proposals
  uint
  {
    proposer: principal,
    proposal-type: (string-ascii 20),
    target: principal,
    target-id: uint,
    description: (string-utf8 300),
    yes-votes: uint,
    no-votes: uint,
    created-at: uint,
    ends-at: uint,
    executed: bool,
    passed: bool
  }
)

(define-map proposal-votes
  { proposal-id: uint, voter: principal }
  { vote-weight: uint, vote-yes: bool }
)

;; Private Functions
(define-private (calculate-voting-power (reputation uint))
  (+ u1 (/ reputation u10))
)

(define-private (is-member-active (member principal))
  (match (map-get? members member)
    member-data
      (and
        (> (get stake member-data) u0)
        (not (get is-suspended member-data))
      )
    false
  )
)

(define-private (get-member-reputation (member principal))
  (default-to u0
    (get reputation (map-get? members member))
  )
)

;; Read-Only Functions
(define-read-only (get-member (member principal))
  (map-get? members member)
)

(define-read-only (get-review (review-id uint))
  (map-get? reviews review-id)
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (has-voted-on-review (review-id uint) (voter principal))
  (is-some (map-get? review-votes { review-id: review-id, voter: voter }))
)

(define-read-only (has-voted-on-proposal (proposal-id uint) (voter principal))
  (is-some (map-get? proposal-votes { proposal-id: proposal-id, voter: voter }))
)

(define-read-only (get-minimum-stake)
  (var-get minimum-stake)
)

(define-read-only (get-member-count)
  (var-get member-count)
)

(define-read-only (get-review-count)
  (var-get review-count)
)

(define-read-only (get-proposal-count)
  (var-get proposal-count)
)

(define-read-only (get-voting-period)
  (var-get voting-period)
)

;; Public Functions

;; Join the DAO by staking STX
(define-public (join-dao (stake-amount uint))
  (let
    (
      (sender tx-sender)
    )
    (asserts! (is-none (map-get? members sender)) err-already-member)
    (asserts! (>= stake-amount (var-get minimum-stake)) err-insufficient-stake)
    
    (try! (stx-transfer? stake-amount sender (as-contract tx-sender)))
    
    (map-set members sender {
      stake: stake-amount,
      reputation: u10,
      total-reviews: u0,
      joined-at: stacks-block-height,
      is-suspended: false,
      suspension-end: u0
    })
    
    (var-set member-count (+ (var-get member-count) u1))
    (ok true)
  )
)

;; Leave the DAO and withdraw stake
(define-public (leave-dao)
  (let
    (
      (sender tx-sender)
      (member-data (unwrap! (map-get? members sender) err-not-member))
      (stake-to-return (get stake member-data))
    )
    (asserts! (not (get is-suspended member-data)) err-member-suspended)
    
    (try! (as-contract (stx-transfer? stake-to-return tx-sender sender)))
    
    (map-delete members sender)
    (var-set member-count (- (var-get member-count) u1))
    (ok stake-to-return)
  )
)

;; Submit a film review
(define-public (submit-review
    (film-title (string-ascii 100))
    (film-year uint)
    (film-genre (string-ascii 50))
    (film-director (string-ascii 100))
    (rating uint)
    (critique (string-utf8 500))
  )
  (let
    (
      (sender tx-sender)
      (member-data (unwrap! (map-get? members sender) err-not-member))
      (review-id (+ (var-get review-count) u1))
    )
    (asserts! (is-member-active sender) err-member-suspended)
    (asserts! (and (>= rating u1) (<= rating u10)) err-invalid-rating)
    
    (map-set reviews review-id {
      reviewer: sender,
      film-title: film-title,
      film-year: film-year,
      film-genre: film-genre,
      film-director: film-director,
      rating: rating,
      critique: critique,
      upvotes: u0,
      downvotes: u0,
      net-score: 0,
      submitted-at: stacks-block-height,
      is-removed: false
    })
    
    (map-set members sender
      (merge member-data { total-reviews: (+ (get total-reviews member-data) u1) })
    )
    
    (var-set review-count review-id)
    (ok review-id)
  )
)

;; Vote on a review
(define-public (vote-on-review (review-id uint) (upvote bool))
  (let
    (
      (sender tx-sender)
      (member-data (unwrap! (map-get? members sender) err-not-member))
      (review-data (unwrap! (map-get? reviews review-id) err-review-not-found))
      (reviewer (get reviewer review-data))
      (reviewer-data (unwrap! (map-get? members reviewer) err-not-member))
    )
    (asserts! (is-member-active sender) err-member-suspended)
    (asserts! (not (is-eq sender reviewer)) err-cannot-vote-own-review)
    (asserts! (not (get is-removed review-data)) err-review-not-found)
    (asserts! (is-none (map-get? review-votes { review-id: review-id, voter: sender }))
      err-already-voted)
    
    ;; Record vote
    (map-set review-votes
      { review-id: review-id, voter: sender }
      { vote-type: upvote }
    )
    
    ;; Update review scores
    (if upvote
      (begin
        (map-set reviews review-id
          (merge review-data {
            upvotes: (+ (get upvotes review-data) u1),
            net-score: (+ (get net-score review-data) 1)
          })
        )
        ;; Increase reviewer reputation
        (map-set members reviewer
          (merge reviewer-data {
            reputation: (+ (get reputation reviewer-data) (var-get upvote-reputation-gain))
          })
        )
      )
      (begin
        (map-set reviews review-id
          (merge review-data {
            downvotes: (+ (get downvotes review-data) u1),
            net-score: (- (get net-score review-data) 1)
          })
        )
        ;; Decrease reviewer reputation (but not below 0)
        (let ((current-rep (get reputation reviewer-data)))
          (map-set members reviewer
            (merge reviewer-data {
              reputation: (if (> current-rep (var-get downvote-reputation-loss))
                (- current-rep (var-get downvote-reputation-loss))
                u0
              )
            })
          )
        )
      )
    )
    (ok true)
  )
)

;; Create a governance proposal
(define-public (create-proposal
    (proposal-type (string-ascii 20))
    (target principal)
    (target-id uint)
    (description (string-utf8 300))
  )
  (let
    (
      (sender tx-sender)
      (member-data (unwrap! (map-get? members sender) err-not-member))
      (proposal-id (+ (var-get proposal-count) u1))
    )
    (asserts! (is-member-active sender) err-member-suspended)
    (asserts! (>= (get reputation member-data) (var-get min-reputation-to-propose))
      err-insufficient-reputation)
    
    (map-set proposals proposal-id {
      proposer: sender,
      proposal-type: proposal-type,
      target: target,
      target-id: target-id,
      description: description,
      yes-votes: u0,
      no-votes: u0,
      created-at: stacks-block-height,
      ends-at: (+ stacks-block-height (var-get voting-period)),
      executed: false,
      passed: false
    })
    
    (var-set proposal-count proposal-id)
    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-yes bool))
  (let
    (
      (sender tx-sender)
      (member-data (unwrap! (map-get? members sender) err-not-member))
      (proposal-data (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (reputation (get reputation member-data))
      (voting-power (calculate-voting-power reputation))
    )
    (asserts! (is-member-active sender) err-member-suspended)
    (asserts! (< stacks-block-height (get ends-at proposal-data)) err-voting-closed)
    (asserts! (is-none (map-get? proposal-votes { proposal-id: proposal-id, voter: sender }))
      err-already-voted)
    
    (map-set proposal-votes
      { proposal-id: proposal-id, voter: sender }
      { vote-weight: voting-power, vote-yes: vote-yes }
    )
    
    (if vote-yes
      (map-set proposals proposal-id
        (merge proposal-data {
          yes-votes: (+ (get yes-votes proposal-data) voting-power)
        })
      )
      (map-set proposals proposal-id
        (merge proposal-data {
          no-votes: (+ (get no-votes proposal-data) voting-power)
        })
      )
    )
    (ok true)
  )
)

;; Execute a proposal after voting period
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal-data (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (yes-votes (get yes-votes proposal-data))
      (no-votes (get no-votes proposal-data))
      (passed (> yes-votes no-votes))
    )
    (asserts! (>= stacks-block-height (get ends-at proposal-data)) err-voting-active)
    (asserts! (not (get executed proposal-data)) err-proposal-not-found)
    
    ;; Mark proposal as executed
    (map-set proposals proposal-id
      (merge proposal-data {
        executed: true,
        passed: passed
      })
    )
    
    ;; Execute action if passed
    (if passed
      (begin
        (if (is-eq (get proposal-type proposal-data) "suspend-member")
          (match (map-get? members (get target proposal-data))
            target-member
              (map-set members (get target proposal-data)
                (merge target-member {
                  is-suspended: true,
                  suspension-end: (+ stacks-block-height u4320) ;; ~30 days
                })
              )
            false
          )
          true
        )
        
        (if (is-eq (get proposal-type proposal-data) "remove-review")
          (match (map-get? reviews (get target-id proposal-data))
            review-data
              (map-set reviews (get target-id proposal-data)
                (merge review-data { is-removed: true })
              )
            false
          )
          true
        )
        
        (ok true)
      )
      (ok false)
    )
  )
)

;; Admin function to update minimum stake
(define-public (set-minimum-stake (new-minimum uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set minimum-stake new-minimum)
    (ok true)
  )
)

;; Admin function to update voting period
(define-public (set-voting-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set voting-period new-period)
    (ok true)
  )
)

;; Admin function to update minimum reputation to propose
(define-public (set-min-reputation-to-propose (new-minimum uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set min-reputation-to-propose new-minimum)
    (ok true)
  )
)

;; title: ratereel
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

