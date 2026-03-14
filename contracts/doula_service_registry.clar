;; title: doula_service_registry
;; version: 1.0.0
;; summary: Smart contract for Doula Service Registry

;; Error constants
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

;; Data structures
(define-map doulaProfiles
  { doula-id: principal }
  {
    name: (string-ascii 100),
    specialty: (string-ascii 50),
    experience-years: uint,
    hourly-rate: uint,
    created-at: uint,
    active: bool
  }
)

(define-map clientReviews
  { review-id: uint }
  {
    doula-id: principal,
    client-id: principal,
    rating: uint,
    comment: (string-ascii 200),
    created-at: uint
  }
)

(define-map appointments
  { appointment-id: uint }
  {
    doula-id: principal,
    client-id: principal,
    appointment-date: uint,
    status: (string-ascii 20),
    notes: (string-ascii 150)
  }
)

(define-data-var nextReviewId uint u0)
(define-data-var nextAppointmentId uint u0)

;; Register a new doula
(define-public (registerDoula
  (name (string-ascii 100))
  (specialty (string-ascii 50))
  (experience-years uint)
  (hourly-rate uint)
)
  (let ((doula-exists (map-get? doulaProfiles { doula-id: tx-sender })))
    (if (is-some doula-exists)
      (err ERR-ALREADY-EXISTS)
      (ok (map-set doulaProfiles
        { doula-id: tx-sender }
        {
          name: name,
          specialty: specialty,
          experience-years: experience-years,
          hourly-rate: hourly-rate,
          created-at: burn-block-height,
          active: true
        }
      ))
    )
  )
)

;; Update doula status
(define-public (toggleDoulaStatus (doula-id principal) (is-active bool))
  (let ((doula (map-get? doulaProfiles { doula-id: doula-id })))
    (if (is-none doula)
      (err ERR-NOT-FOUND)
      (if (not (is-eq tx-sender doula-id))
        (err ERR-UNAUTHORIZED)
        (ok (map-set doulaProfiles
          { doula-id: doula-id }
          (merge (unwrap-panic doula) { active: is-active })
        ))
      )
    )
  )
)

;; Create appointment
(define-public (scheduleAppointment
  (doula-id principal)
  (appointment-date uint)
  (notes (string-ascii 150))
)
  (let ((doula (map-get? doulaProfiles { doula-id: doula-id })))
    (if (is-none doula)
      (err ERR-NOT-FOUND)
      (let ((appt-id (var-get nextAppointmentId)))
        (map-set appointments
          { appointment-id: appt-id }
          {
            doula-id: doula-id,
            client-id: tx-sender,
            appointment-date: appointment-date,
            status: "scheduled",
            notes: notes
          }
        )
        (var-set nextAppointmentId (+ appt-id u1))
        (ok appt-id)
      )
    )
  )
)

;; Submit review for doula
(define-public (submitReview
  (doula-id principal)
  (rating uint)
  (comment (string-ascii 200))
)
  (if (or (< rating u1) (> rating u5))
    (err ERR-INVALID-INPUT)
    (let ((review-id (var-get nextReviewId)))
      (map-set clientReviews
        { review-id: review-id }
        {
          doula-id: doula-id,
          client-id: tx-sender,
          rating: rating,
          comment: comment,
          created-at: burn-block-height
        }
      )
      (var-set nextReviewId (+ review-id u1))
      (ok review-id)
    )
  )
)

;; Get doula profile (read-only)
(define-read-only (getDoulaProfile (doula-id principal))
  (map-get? doulaProfiles { doula-id: doula-id })
)

;; Get appointment details (read-only)
(define-read-only (getAppointment (appointment-id uint))
  (map-get? appointments { appointment-id: appointment-id })
)

;; Get review (read-only)
(define-read-only (getReview (review-id uint))
  (map-get? clientReviews { review-id: review-id })
)
