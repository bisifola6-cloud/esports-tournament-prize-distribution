;; title: esports_tournament_prize_distribution
;; version: 1.0.0
;; summary: Smart contract for Esports Tournament Prize Distribution

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-AMOUNT u400)
(define-constant ERR-ALREADY-CLAIMED u409)
(define-constant ERR-TOURNAMENT-CLOSED u410)

(define-data-var tournament-owner principal tx-sender)
(define-data-var total-prize-pool uint u0)
(define-data-var tournament-status (string-ascii 10) "active")
(define-data-var distribution-block-height uint u0)

(define-map tournaments
  { tournament-id: uint }
  { name: (string-ascii 64), prize-pool: uint, participant-count: uint, created-block: uint }
)

(define-map prize-claims
  { tournament-id: uint, player-address: principal }
  { rank: uint, prize-amount: uint, claimed: bool, claim-block: uint }
)

(define-map tournament-rankings
  { tournament-id: uint, rank: uint }
  { player-address: principal, score: uint }
)

(define-public (create-tournament (tournament-id uint) (name (string-ascii 64)) (prize-pool uint))
  (begin
    (asserts! (is-eq tx-sender (var-get tournament-owner)) (err ERR-UNAUTHORIZED))
    (asserts! (> prize-pool u0) (err ERR-INVALID-AMOUNT))
    (map-set tournaments
      { tournament-id: tournament-id }
      { name: name, prize-pool: prize-pool, participant-count: u0, created-block: burn-block-height }
    )
    (var-set total-prize-pool (+ (var-get total-prize-pool) prize-pool))
    (ok tournament-id)
  )
)

(define-public (set-player-ranking (tournament-id uint) (rank uint) (player principal) (score uint))
  (begin
    (asserts! (is-eq tx-sender (var-get tournament-owner)) (err ERR-UNAUTHORIZED))
    (map-set tournament-rankings
      { tournament-id: tournament-id, rank: rank }
      { player-address: player, score: score }
    )
    (ok true)
  )
)

(define-public (allocate-prize (tournament-id uint) (player principal) (rank uint) (prize-amount uint))
  (begin
    (asserts! (is-eq tx-sender (var-get tournament-owner)) (err ERR-UNAUTHORIZED))
    (asserts! (> prize-amount u0) (err ERR-INVALID-AMOUNT))
    (asserts! (is-eq (var-get tournament-status) "active") (err ERR-TOURNAMENT-CLOSED))
    (map-set prize-claims
      { tournament-id: tournament-id, player-address: player }
      { rank: rank, prize-amount: prize-amount, claimed: false, claim-block: u0 }
    )
    (ok prize-amount)
  )
)

(define-public (claim-prize (tournament-id uint))
  (let ((claim-data (map-get? prize-claims { tournament-id: tournament-id, player-address: tx-sender })))
    (match claim-data
      claim-info (if (get claimed claim-info)
        (err ERR-ALREADY-CLAIMED)
        (begin
          (map-set prize-claims
            { tournament-id: tournament-id, player-address: tx-sender }
            { rank: (get rank claim-info), prize-amount: (get prize-amount claim-info), claimed: true, claim-block: burn-block-height }
          )
          (ok (get prize-amount claim-info))
        )
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (close-tournament)
  (begin
    (asserts! (is-eq tx-sender (var-get tournament-owner)) (err ERR-UNAUTHORIZED))
    (var-set tournament-status "closed")
    (var-set distribution-block-height burn-block-height)
    (ok true)
  )
)

(define-read-only (get-tournament-info (tournament-id uint))
  (map-get? tournaments { tournament-id: tournament-id })
)

(define-read-only (get-player-prize (tournament-id uint) (player principal))
  (map-get? prize-claims { tournament-id: tournament-id, player-address: player })
)

(define-read-only (get-player-ranking (tournament-id uint) (rank uint))
  (map-get? tournament-rankings { tournament-id: tournament-id, rank: rank })
)
