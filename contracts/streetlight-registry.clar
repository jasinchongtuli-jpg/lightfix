;; Streetlight Registry Contract
;; Manages streetlight inventory, locations, and basic operational status

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))

;; Data structures
(define-map streetlights
  { streetlight-id: uint }
  {
    location: { latitude: int, longitude: int },
    address: (string-ascii 200),
    installation-date: uint,
    light-type: (string-ascii 50),
    power-rating: uint,
    pole-height: uint,
    status: (string-ascii 20),
    last-maintenance: uint,
    registered-by: principal,
    registration-block: uint
  }
)

(define-map authorized-admins
  { admin: principal }
  { authorized: bool, authorized-at: uint }
)

(define-map location-index
  { latitude-zone: int, longitude-zone: int }
  { streetlight-count: uint }
)

(define-data-var next-streetlight-id uint u1)
(define-data-var total-streetlights uint u0)
(define-data-var active-streetlights uint u0)

;; Authorization functions
(define-public (authorize-admin (admin principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-admins
      { admin: admin }
      { authorized: true, authorized-at: burn-block-height }
    ))
  )
)

(define-public (revoke-admin (admin principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-admins
      { admin: admin }
      { authorized: false, authorized-at: burn-block-height }
    ))
  )
)

(define-private (is-authorized (user principal))
  (or
    (is-eq user contract-owner)
    (match (map-get? authorized-admins { admin: user })
      some-admin (get authorized some-admin)
      false
    )
  )
)

;; Core streetlight management functions
(define-public (register-streetlight
  (latitude int)
  (longitude int)
  (address (string-ascii 200))
  (light-type (string-ascii 50))
  (power-rating uint)
  (pole-height uint)
  )
  (let
    (
      (streetlight-id (var-get next-streetlight-id))
      (lat-zone (/ latitude 1000))
      (lon-zone (/ longitude 1000))
    )
    (asserts! (is-authorized tx-sender) err-unauthorized)
    (asserts! (> (len address) u0) err-invalid-input)
    (asserts! (> (len light-type) u0) err-invalid-input)
    (asserts! (> power-rating u0) err-invalid-input)
    (asserts! (> pole-height u0) err-invalid-input)
    
    ;; Register the streetlight
    (map-set streetlights
      { streetlight-id: streetlight-id }
      {
        location: { latitude: latitude, longitude: longitude },
        address: address,
        installation-date: burn-block-height,
        light-type: light-type,
        power-rating: power-rating,
        pole-height: pole-height,
        status: "operational",
        last-maintenance: burn-block-height,
        registered-by: tx-sender,
        registration-block: burn-block-height
      }
    )
    
    ;; Update location index
    (map-set location-index
      { latitude-zone: lat-zone, longitude-zone: lon-zone }
      {
        streetlight-count: (+ (get-zone-count lat-zone lon-zone) u1)
      }
    )
    
    ;; Update counters
    (var-set next-streetlight-id (+ streetlight-id u1))
    (var-set total-streetlights (+ (var-get total-streetlights) u1))
    (var-set active-streetlights (+ (var-get active-streetlights) u1))
    
    (ok streetlight-id)
  )
)

(define-public (update-streetlight-status (streetlight-id uint) (new-status (string-ascii 20)))
  (let
    (
      (streetlight-data (unwrap! (map-get? streetlights { streetlight-id: streetlight-id }) err-not-found))
      (current-status (get status streetlight-data))
    )
    (asserts! (is-authorized tx-sender) err-unauthorized)
    (asserts! (> (len new-status) u0) err-invalid-input)
    
    ;; Update active streetlight count
    (if (and (is-eq current-status "operational") (not (is-eq new-status "operational")))
      (var-set active-streetlights (- (var-get active-streetlights) u1))
      (if (and (not (is-eq current-status "operational")) (is-eq new-status "operational"))
        (var-set active-streetlights (+ (var-get active-streetlights) u1))
        true
      )
    )
    
    (ok (map-set streetlights
      { streetlight-id: streetlight-id }
      (merge streetlight-data { status: new-status, last-maintenance: burn-block-height })
    ))
  )
)

(define-public (update-maintenance-date (streetlight-id uint))
  (let
    (
      (streetlight-data (unwrap! (map-get? streetlights { streetlight-id: streetlight-id }) err-not-found))
    )
    (asserts! (is-authorized tx-sender) err-unauthorized)
    
    (ok (map-set streetlights
      { streetlight-id: streetlight-id }
      (merge streetlight-data { last-maintenance: burn-block-height })
    ))
  )
)

;; Read-only functions
(define-read-only (get-streetlight-info (streetlight-id uint))
  (map-get? streetlights { streetlight-id: streetlight-id })
)

(define-read-only (get-streetlight-location (streetlight-id uint))
  (match (map-get? streetlights { streetlight-id: streetlight-id })
    some-streetlight (some (get location some-streetlight))
    none
  )
)

(define-read-only (get-streetlight-status (streetlight-id uint))
  (match (map-get? streetlights { streetlight-id: streetlight-id })
    some-streetlight (some (get status some-streetlight))
    none
  )
)

(define-read-only (get-zone-count (lat-zone int) (lon-zone int))
  (default-to u0
    (get streetlight-count
      (map-get? location-index { latitude-zone: lat-zone, longitude-zone: lon-zone })
    )
  )
)

(define-read-only (get-total-streetlights)
  (var-get total-streetlights)
)

(define-read-only (get-active-streetlights)
  (var-get active-streetlights)
)

(define-read-only (get-next-streetlight-id)
  (var-get next-streetlight-id)
)

(define-read-only (is-admin (user principal))
  (is-authorized user)
)

(define-read-only (get-contract-owner)
  contract-owner
)


