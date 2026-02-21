;; title: railroad_track_maintenance_registry
;; version: 1.0.0
;; summary: Smart contract for Railroad Track Maintenance Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-EXISTS u409)

(define-data-var contract-owner principal tx-sender)
(define-data-var total-tracks uint u0)

(define-map tracks
  { track-id: uint }
  { 
    track-name: (string-ascii 100),
    location: (string-ascii 150),
    length-miles: uint,
    condition-status: (string-ascii 20),
    created-at: uint,
    last-inspected: uint,
    owner: principal
  }
)

(define-map maintenance-records
  { record-id: uint }
  {
    track-id: uint,
    maintenance-type: (string-ascii 50),
    description: (string-ascii 200),
    cost-cents: uint,
    performed-by: principal,
    completion-date: uint,
    recorded-at: uint
  }
)

(define-map track-inspection-logs
  { log-id: uint }
  {
    track-id: uint,
    inspector: principal,
    findings: (string-ascii 200),
    inspection-date: uint,
    severity-level: uint
  }
)

(define-data-var next-record-id uint u1)
(define-data-var next-log-id uint u1)

(define-public (register-track (track-name (string-ascii 100)) (location (string-ascii 150)) (length-miles uint))
  (let ((track-id (+ (var-get total-tracks) u1)))
    (if (is-eq (var-get contract-owner) tx-sender)
      (begin
        (map-set tracks
          { track-id: track-id }
          {
            track-name: track-name,
            location: location,
            length-miles: length-miles,
            condition-status: "new",
            created-at: burn-block-height,
            last-inspected: u0,
            owner: tx-sender
          }
        )
        (var-set total-tracks track-id)
        (ok track-id)
      )
      (err ERR-UNAUTHORIZED)
    )
  )
)

(define-public (record-maintenance (track-id uint) (maintenance-type (string-ascii 50)) (description (string-ascii 200)) (cost-cents uint))
  (let ((record-id (var-get next-record-id)))
    (match (map-get? tracks { track-id: track-id })
      track-data
      (begin
        (map-set maintenance-records
          { record-id: record-id }
          {
            track-id: track-id,
            maintenance-type: maintenance-type,
            description: description,
            cost-cents: cost-cents,
            performed-by: tx-sender,
            completion-date: burn-block-height,
            recorded-at: burn-block-height
          }
        )
        (var-set next-record-id (+ record-id u1))
        (ok record-id)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (update-track-condition (track-id uint) (condition-status (string-ascii 20)))
  (match (map-get? tracks { track-id: track-id })
    track-data
    (if (is-eq (get owner track-data) tx-sender)
      (begin
        (map-set tracks
          { track-id: track-id }
          (merge track-data { condition-status: condition-status, last-inspected: burn-block-height })
        )
        (ok true)
      )
      (err ERR-UNAUTHORIZED)
    )
    (err ERR-NOT-FOUND)
  )
)

(define-public (log-inspection (track-id uint) (findings (string-ascii 200)) (severity-level uint))
  (let ((log-id (var-get next-log-id)))
    (match (map-get? tracks { track-id: track-id })
      track-data
      (begin
        (map-set track-inspection-logs
          { log-id: log-id }
          {
            track-id: track-id,
            inspector: tx-sender,
            findings: findings,
            inspection-date: burn-block-height,
            severity-level: severity-level
          }
        )
        (var-set next-log-id (+ log-id u1))
        (ok log-id)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-track-info (track-id uint))
  (map-get? tracks { track-id: track-id })
)

(define-read-only (get-maintenance-record (record-id uint))
  (map-get? maintenance-records { record-id: record-id })
)

(define-read-only (get-total-tracks)
  (ok (var-get total-tracks))
)
