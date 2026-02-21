;; title: film_festival_submission_registry
;; version: 1.0.0
;; summary: Smart contract for Film Festival Submission Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-STATUS u400)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant CONTRACT-OWNER tx-sender)

(define-data-var festival-counter uint u0)
(define-data-var submission-counter uint u0)

(define-map festivals
  { festival-id: uint }
  { name: (string-ascii 128), owner: principal, created-at: uint, active: bool }
)

(define-map submissions
  { submission-id: uint }
  { 
    festival-id: uint,
    filmmaker: principal,
    title: (string-utf8 256),
    status: (string-ascii 16),
    submitted-at: uint,
    score: uint
  }
)

(define-map festival-submissions
  { festival-id: uint, submission-id: uint }
  { exists: bool }
)

(define-public (create-festival (name (string-ascii 128)))
  (let ((festival-id (var-get festival-counter)))
    (map-set festivals 
      { festival-id: festival-id }
      { 
        name: name,
        owner: tx-sender,
        created-at: burn-block-height,
        active: true
      }
    )
    (var-set festival-counter (+ festival-id u1))
    (ok festival-id)
  )
)

(define-public (submit-film (festival-id uint) (title (string-utf8 256)))
  (let (
    (festival (map-get? festivals { festival-id: festival-id }))
    (submission-id (var-get submission-counter))
  )
    (if (is-none festival)
      (err ERR-NOT-FOUND)
      (begin
        (map-set submissions
          { submission-id: submission-id }
          {
            festival-id: festival-id,
            filmmaker: tx-sender,
            title: title,
            status: "pending",
            submitted-at: burn-block-height,
            score: u0
          }
        )
        (map-set festival-submissions
          { festival-id: festival-id, submission-id: submission-id }
          { exists: true }
        )
        (var-set submission-counter (+ submission-id u1))
        (ok submission-id)
      )
    )
  )
)

(define-public (review-submission (submission-id uint) (status (string-ascii 16)) (score uint))
  (let ((submission (map-get? submissions { submission-id: submission-id })))
    (if (is-none submission)
      (err ERR-NOT-FOUND)
      (begin
        (map-set submissions
          { submission-id: submission-id }
          (merge (unwrap-panic submission) { status: status, score: score })
        )
        (ok true)
      )
    )
  )
)

(define-public (withdraw-submission (submission-id uint))
  (let ((submission (map-get? submissions { submission-id: submission-id })))
    (if (is-none submission)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get filmmaker (unwrap-panic submission)) tx-sender))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set submissions
            { submission-id: submission-id }
            (merge (unwrap-panic submission) { status: "withdrawn" })
          )
          (ok true)
        )
      )
    )
  )
)

(define-read-only (get-festival (festival-id uint))
  (map-get? festivals { festival-id: festival-id })
)

(define-read-only (get-submission (submission-id uint))
  (map-get? submissions { submission-id: submission-id })
)

(define-read-only (get-submission-count)
  (ok (var-get submission-counter))
)
