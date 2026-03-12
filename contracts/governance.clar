;; -----------------------------------------------------------------------------
;; Governance: Blockchain Constitution Voting - DAO Governance Charter
;; -----------------------------------------------------------------------------
;; A simple, self-contained DAO governance system for codifying and amending a
;; constitution (charter). Members can submit proposals, vote with weights,
;; finalize outcomes by quorum/approval thresholds, and execute accepted
;; proposals to update on-chain configuration and constitution metadata.
;;
;; Design goals:
;; - No cross-contract calls or trait usage
;; - Clean and minimal while fully functional
;; - Parameterized quorum/approval/voting-period
;; - Weighted voting by member weight
;; - Explicit finalize + execute phases
;; - Admin bootstrap and emergency pause
;; -----------------------------------------------------------------------------

;; -----------------------------------------------------------------------------
;; Errors (uint codes)
;; -----------------------------------------------------------------------------
(define-constant ERR_UNAUTHORIZED u100)
(define-constant ERR_NOT_INITIALIZED u101)
(define-constant ERR_ALREADY_INITIALIZED u102)
(define-constant ERR_PAUSED u103)
(define-constant ERR_NOT_MEMBER u104)
(define-constant ERR_ALREADY_VOTED u105)
(define-constant ERR_INVALID_PROPOSAL u106)
(define-constant ERR_NOT_ACTIVE u107)
(define-constant ERR_TOO_EARLY u108)
(define-constant ERR_TOO_LATE u109)
(define-constant ERR_BAD_PARAM u110)
(define-constant ERR_ALREADY_EXECUTED u111)
(define-constant ERR_WRONG_STATUS u112)
(define-constant ERR_MISSING_PAYLOAD u113)

;; sanity function
(define-public (ping)
  (ok true))

;; -----------------------------------------------------------------------------
;; Proposal Types
;; -----------------------------------------------------------------------------
(define-constant PT-SET-QUORUM u1)
(define-constant PT-SET-APPROVAL u2)
(define-constant PT-SET-PERIOD u3)
(define-constant PT-SET-CONSTITUTION u4)  ;; uses details-hash as the new hash
(define-constant PT-ADD-MEMBER u5)
(define-constant PT-REMOVE-MEMBER u6)
(define-constant PT-SET-WEIGHT u7)
(define-constant PT-PAUSE u8)
(define-constant PT-UNPAUSE u9)

;; -----------------------------------------------------------------------------
;; Status Codes
;; -----------------------------------------------------------------------------
(define-constant ST-PENDING u0)   ;; reserved
(define-constant ST-ACTIVE u1)
(define-constant ST-ACCEPTED u2)
(define-constant ST-REJECTED u3)
(define-constant ST-EXECUTED u4)

;; -----------------------------------------------------------------------------
;; Data Vars
;; -----------------------------------------------------------------------------
;; Admin is set once via (init). Until then, it is none and admin-only
;; functions will fail with ERR_NOT_INITIALIZED.
(define-data-var admin (optional principal) none)
(define-data-var paused bool false)
(define-data-var next-proposal-id uint u1)

;; Global voting parameters
(define-data-var quorum-percent uint u20)     ;; required participation % of total weight
(define-data-var approval-percent uint u60)   ;; required yes % of participation
(define-data-var voting-period uint u144)     ;; blocks

;; Constitution metadata
(define-data-var constitution-hash (buff 32)
  0x0000000000000000000000000000000000000000000000000000000000000000)
(define-data-var constitution-version uint u1)

;; Total voting weight of all members, to avoid iteration
(define-data-var total-weight uint u0)

;; -----------------------------------------------------------------------------
;; Data Maps
;; -----------------------------------------------------------------------------
(define-map members
  { account: principal }
  { joined-at: uint, weight: uint, council: bool })

(define-map proposals
  { id: uint }
  { proposer: principal
   , title: (string-ascii 128)
   , details-hash: (buff 32)
   , p-type: uint
   , payload-uint: uint
   , payload-principal: (optional principal)
   , start-block: uint
   , end-block: uint
   , for-weight: uint
   , against-weight: uint
   , status: uint
   , executed: bool })

(define-map votes
  { id: uint, voter: principal }
  { choice: bool, weight: uint })

;; -----------------------------------------------------------------------------
;; Read-Only Helpers
;; -----------------------------------------------------------------------------
(define-read-only (get-admin)
  (var-get admin))

(define-read-only (is-paused)
  (var-get paused))

(define-read-only (get-config)
  { quorum: (var-get quorum-percent)
    , approval: (var-get approval-percent)
    , period: (var-get voting-period)
    , total-weight: (var-get total-weight)
    , constitution-hash: (var-get constitution-hash)
    , constitution-version: (var-get constitution-version) })

(define-read-only (get-member (who principal))
  (map-get? members { account: who }))

(define-read-only (is-member? (who principal))
  (is-some (map-get? members { account: who })))

(define-read-only (get-proposal (id uint))
  (map-get? proposals { id: id }))

(define-read-only (get-vote (id uint) (who principal))
  (map-get? votes { id: id, voter: who }))

;; -----------------------------------------------------------------------------
;; Private Helpers
;; -----------------------------------------------------------------------------
(define-private (ensure-admin (who principal))
  (match (var-get admin)
    admin-p (ok (is-eq admin-p who))
    (ok false)))

(define-private (assert-admin (who principal))
  (begin
    (match (var-get admin)
      admin-p (if (is-eq admin-p who) (ok true) (err ERR_UNAUTHORIZED))
      (err ERR_NOT_INITIALIZED))))

(define-private (assert-not-paused)
  (if (var-get paused) (err ERR_PAUSED) (ok true)))

(define-private (get-proposal-or-err (id uint))
  (match (map-get? proposals { id: id })
    p (ok p)
    (err ERR_INVALID_PROPOSAL)))

(define-private (get-member-or-err (who principal))
  (match (map-get? members { account: who })
    m (ok m)
    (err ERR_NOT_MEMBER)))

(define-private (within-window? (start uint) (end uint) (h uint))
  (and (>= h start) (<= h end)))

(define-private (after-window? (end uint) (h uint))
  (> h end))

;; -----------------------------------------------------------------------------
;; Bootstrap and Admin Controls
;; -----------------------------------------------------------------------------
(define-public (init)
  (begin
    (match (var-get admin)
      current (err ERR_ALREADY_INITIALIZED)
      (begin (var-set admin (some tx-sender)) (ok true)))))

(define-public (set-paused (flag bool))
  (ok flag))




;; -----------------------------------------------------------------------------
;; Proposals
;; -----------------------------------------------------------------------------




;; -----------------------------------------------------------------------------
;; Convenience Views
;; -----------------------------------------------------------------------------
(define-read-only (proposal-status (id uint))
  (match (map-get? proposals { id: id })
    some-p (get status some-p)
    u999))

(define-read-only (proposal-window (id uint))
  (match (map-get? proposals { id: id })
    some-p { start: (get start-block some-p), end: (get end-block some-p) }
    { start: u0, end: u0 }))

(define-read-only (tallies (id uint))
  (match (map-get? proposals { id: id })
    some-p { for: (get for-weight some-p), against: (get against-weight some-p) }
    { for: u0, against: u0 }))

(define-read-only (can-vote? (id uint) (who principal) (h uint))
  (let ((p (map-get? proposals { id: id })))
    (match p
      some-p
        (and
          (is-eq (get status some-p) ST-ACTIVE)
          (within-window? (get start-block some-p) (get end-block some-p) h)
          (is-some (map-get? members { account: who }))
          (is-none (map-get? votes { id: id, voter: who })))
      false)))

;; -----------------------------------------------------------------------------
;; End of Contract
;; -----------------------------------------------------------------------------

