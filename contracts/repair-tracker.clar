;; Repair Tracker Contract
;; Manages streetlight repair requests, contractor assignments, and completion tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-invalid-status (err u205))
(define-constant err-contractor-not-authorized (err u206))
(define-constant err-repair-not-assigned (err u207))
(define-constant err-repair-already-completed (err u208))

;; Data structures
(define-map repair-requests
  { repair-id: uint }
  {
    streetlight-id: uint,
    reported-by: principal,
    report-date: uint,
    issue-type: (string-ascii 100),
    priority: (string-ascii 20),
    description: (string-ascii 500),
    estimated-cost: uint,
    status: (string-ascii 20),
    assigned-contractor: (optional principal),
    assignment-date: (optional uint),
    completion-date: (optional uint),
    actual-cost: (optional uint),
    completion-notes: (optional (string-ascii 500)),
    verified-by: (optional principal),
    verification-date: (optional uint)
  }
)

(define-map authorized-contractors
  { contractor: principal }
  {
    authorized: bool,
    specialization: (string-ascii 100),
    rating: uint,
    total-repairs: uint,
    active-repairs: uint,
    authorized-by: principal,
    authorization-date: uint
  }
)

(define-map repair-history
  { streetlight-id: uint, repair-index: uint }
  { repair-id: uint }
)

(define-map streetlight-repair-count
  { streetlight-id: uint }
  { total-repairs: uint }
)

(define-map contractor-workload
  { contractor: principal, repair-id: uint }
  { assigned-date: uint, status: (string-ascii 20) }
)

(define-data-var next-repair-id uint u1)
(define-data-var total-repairs uint u0)
(define-data-var pending-repairs uint u0)
(define-data-var completed-repairs uint u0)

;; Authorization functions
(define-public (authorize-contractor
  (contractor principal)
  (specialization (string-ascii 100))
  )
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> (len specialization) u0) err-invalid-input)
    
    (ok (map-set authorized-contractors
      { contractor: contractor }
      {
        authorized: true,
        specialization: specialization,
        rating: u5,
        total-repairs: u0,
        active-repairs: u0,
        authorized-by: tx-sender,
        authorization-date: burn-block-height
      }
    ))
  )
)

(define-public (revoke-contractor (contractor principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (let
      (
        (contractor-data (unwrap! (map-get? authorized-contractors { contractor: contractor }) err-not-found))
      )
      (ok (map-set authorized-contractors
        { contractor: contractor }
        (merge contractor-data { authorized: false })
      ))
    )
  )
)

(define-private (is-authorized-contractor (contractor principal))
  (match (map-get? authorized-contractors { contractor: contractor })
    some-contractor (get authorized some-contractor)
    false
  )
)

;; Core repair management functions
(define-public (create-repair-request
  (streetlight-id uint)
  (issue-type (string-ascii 100))
  (priority (string-ascii 20))
  (description (string-ascii 500))
  (estimated-cost uint)
  )
  (let
    (
      (repair-id (var-get next-repair-id))
      (current-count (get-streetlight-repair-count streetlight-id))
    )
    (asserts! (> (len issue-type) u0) err-invalid-input)
    (asserts! (> (len priority) u0) err-invalid-input)
    (asserts! (> (len description) u0) err-invalid-input)
    (asserts! (or (is-eq priority "low") (is-eq priority "medium") (is-eq priority "high") (is-eq priority "urgent")) err-invalid-input)
    
    ;; Create repair request
    (map-set repair-requests
      { repair-id: repair-id }
      {
        streetlight-id: streetlight-id,
        reported-by: tx-sender,
        report-date: burn-block-height,
        issue-type: issue-type,
        priority: priority,
        description: description,
        estimated-cost: estimated-cost,
        status: "reported",
        assigned-contractor: none,
        assignment-date: none,
        completion-date: none,
        actual-cost: none,
        completion-notes: none,
        verified-by: none,
        verification-date: none
      }
    )
    
    ;; Update repair history
    (map-set repair-history
      { streetlight-id: streetlight-id, repair-index: current-count }
      { repair-id: repair-id }
    )
    
    ;; Update streetlight repair count
    (map-set streetlight-repair-count
      { streetlight-id: streetlight-id }
      { total-repairs: (+ current-count u1) }
    )
    
    ;; Update counters
    (var-set next-repair-id (+ repair-id u1))
    (var-set total-repairs (+ (var-get total-repairs) u1))
    (var-set pending-repairs (+ (var-get pending-repairs) u1))
    
    (ok repair-id)
  )
)

(define-public (assign-contractor (repair-id uint) (contractor principal))
  (let
    (
      (repair-data (unwrap! (map-get? repair-requests { repair-id: repair-id }) err-not-found))
      (contractor-data (unwrap! (map-get? authorized-contractors { contractor: contractor }) err-contractor-not-authorized))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get authorized contractor-data) err-contractor-not-authorized)
    (asserts! (is-none (get assigned-contractor repair-data)) err-repair-already-completed)
    (asserts! (is-eq (get status repair-data) "reported") err-invalid-status)
    
    ;; Update repair request
    (map-set repair-requests
      { repair-id: repair-id }
      (merge repair-data {
        assigned-contractor: (some contractor),
        assignment-date: (some burn-block-height),
        status: "assigned"
      })
    )
    
    ;; Update contractor workload
    (map-set contractor-workload
      { contractor: contractor, repair-id: repair-id }
      { assigned-date: burn-block-height, status: "assigned" }
    )
    
    ;; Update contractor active repairs count
    (map-set authorized-contractors
      { contractor: contractor }
      (merge contractor-data {
        active-repairs: (+ (get active-repairs contractor-data) u1)
      })
    )
    
    (ok true)
  )
)

(define-public (update-repair-status (repair-id uint) (new-status (string-ascii 20)))
  (let
    (
      (repair-data (unwrap! (map-get? repair-requests { repair-id: repair-id }) err-not-found))
      (contractor (unwrap! (get assigned-contractor repair-data) err-repair-not-assigned))
    )
    (asserts! (or (is-eq tx-sender contractor) (is-eq tx-sender contract-owner)) err-unauthorized)
    (asserts! (or (is-eq new-status "in-progress") (is-eq new-status "on-hold") (is-eq new-status "completed")) err-invalid-status)
    (asserts! (not (is-eq (get status repair-data) "completed")) err-repair-already-completed)
    
    ;; Update repair status
    (map-set repair-requests
      { repair-id: repair-id }
      (merge repair-data { status: new-status })
    )
    
    ;; Update contractor workload
    (map-set contractor-workload
      { contractor: contractor, repair-id: repair-id }
      { assigned-date: (unwrap-panic (get assignment-date repair-data)), status: new-status }
    )
    
    (ok true)
  )
)

(define-public (complete-repair
  (repair-id uint)
  (actual-cost uint)
  (completion-notes (string-ascii 500))
  )
  (let
    (
      (repair-data (unwrap! (map-get? repair-requests { repair-id: repair-id }) err-not-found))
      (contractor (unwrap! (get assigned-contractor repair-data) err-repair-not-assigned))
      (contractor-data (unwrap! (map-get? authorized-contractors { contractor: contractor }) err-not-found))
    )
    (asserts! (is-eq tx-sender contractor) err-unauthorized)
    (asserts! (not (is-eq (get status repair-data) "completed")) err-repair-already-completed)
    (asserts! (> (len completion-notes) u0) err-invalid-input)
    
    ;; Update repair request as completed
    (map-set repair-requests
      { repair-id: repair-id }
      (merge repair-data {
        status: "completed",
        completion-date: (some burn-block-height),
        actual-cost: (some actual-cost),
        completion-notes: (some completion-notes)
      })
    )
    
    ;; Update contractor workload
    (map-set contractor-workload
      { contractor: contractor, repair-id: repair-id }
      { assigned-date: (unwrap-panic (get assignment-date repair-data)), status: "completed" }
    )
    
    ;; Update contractor stats
    (map-set authorized-contractors
      { contractor: contractor }
      (merge contractor-data {
        total-repairs: (+ (get total-repairs contractor-data) u1),
        active-repairs: (- (get active-repairs contractor-data) u1)
      })
    )
    
    ;; Update global counters
    (var-set pending-repairs (- (var-get pending-repairs) u1))
    (var-set completed-repairs (+ (var-get completed-repairs) u1))
    
    (ok true)
  )
)

(define-public (verify-repair (repair-id uint))
  (let
    (
      (repair-data (unwrap! (map-get? repair-requests { repair-id: repair-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status repair-data) "completed") err-invalid-status)
    
    (ok (map-set repair-requests
      { repair-id: repair-id }
      (merge repair-data {
        verified-by: (some tx-sender),
        verification-date: (some burn-block-height)
      })
    ))
  )
)

;; Read-only functions
(define-read-only (get-repair-info (repair-id uint))
  (map-get? repair-requests { repair-id: repair-id })
)

(define-read-only (get-streetlight-repair-count (streetlight-id uint))
  (default-to u0
    (get total-repairs
      (map-get? streetlight-repair-count { streetlight-id: streetlight-id })
    )
  )
)

(define-read-only (get-contractor-info (contractor principal))
  (map-get? authorized-contractors { contractor: contractor })
)

(define-read-only (get-contractor-active-repairs (contractor principal))
  (default-to u0
    (get active-repairs
      (map-get? authorized-contractors { contractor: contractor })
    )
  )
)

(define-read-only (get-repair-by-streetlight (streetlight-id uint) (repair-index uint))
  (match (map-get? repair-history { streetlight-id: streetlight-id, repair-index: repair-index })
    some-history (map-get? repair-requests { repair-id: (get repair-id some-history) })
    none
  )
)

(define-read-only (get-total-repairs)
  (var-get total-repairs)
)

(define-read-only (get-pending-repairs)
  (var-get pending-repairs)
)

(define-read-only (get-completed-repairs)
  (var-get completed-repairs)
)

(define-read-only (get-next-repair-id)
  (var-get next-repair-id)
)

(define-read-only (is-contractor-authorized (contractor principal))
  (is-authorized-contractor contractor)
)

(define-read-only (get-contract-owner)
  contract-owner
)

