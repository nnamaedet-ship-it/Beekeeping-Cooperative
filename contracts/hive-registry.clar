;; title: hive-registry
;; version: 1.0.0
;; summary: Registry for beekeeping hives with location, production, and health tracking
;; description: Allows beekeepers to register hives, track colony counts, honey production, and health inspections

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-HIVE-NOT-FOUND (err u101))
(define-constant ERR-INVALID-INPUT (err u102))
(define-constant ERR-ALREADY-EXISTS (err u103))
(define-constant ERR-PRODUCTION-NOT-FOUND (err u104))
(define-constant ERR-INSPECTION-NOT-FOUND (err u105))

;; Data Variables
(define-data-var hive-id-nonce uint u0)
(define-data-var production-id-nonce uint u0)
(define-data-var inspection-id-nonce uint u0)
(define-data-var steward (optional principal) none)

;; Data Maps
(define-map hives
  uint
  {
    owner: principal,
    latitude: int,
    longitude: int,
    location-name: (string-ascii 100),
    colony-count: uint,
    active: bool,
    registered-at: uint
  }
)

(define-map hive-ownership principal (list 50 uint))

(define-map honey-production
  uint
  {
    hive-id: uint,
    period: (string-ascii 20),
    quantity-kg: uint,
    quality-grade: (string-ascii 10),
    recorded-at: uint,
    recorded-by: principal
  }
)

(define-map hive-productions uint (list 100 uint))

(define-map health-inspections
  uint
  {
    hive-id: uint,
    inspector: principal,
    disease-detected: bool,
    disease-type: (optional (string-ascii 50)),
    colony-health: (string-ascii 20),
    notes: (string-ascii 200),
    inspection-date: uint
  }
)

(define-map hive-inspections uint (list 100 uint))

;; Private Functions
(define-private (is-authorized (hive-id uint) (caller principal))
  (let ((hive (unwrap! (map-get? hives hive-id) false)))
    (or
      (is-eq caller (get owner hive))
      (is-eq (some caller) (var-get steward))
      (is-eq caller CONTRACT-OWNER)
    )
  )
)

;; Public Functions

;; Register a new hive
(define-public (register-hive (latitude int) (longitude int) (location-name (string-ascii 100)) (colony-count uint))
  (let
    (
      (hive-id (+ (var-get hive-id-nonce) u1))
      (owner-hives (default-to (list) (map-get? hive-ownership tx-sender)))
    )
    (asserts! (and (> colony-count u0) (<= colony-count u1000)) ERR-INVALID-INPUT)
    (asserts! (and (>= latitude -90000000) (<= latitude 90000000)) ERR-INVALID-INPUT)
    (asserts! (and (>= longitude -180000000) (<= longitude 180000000)) ERR-INVALID-INPUT)
    
    (map-set hives hive-id {
      owner: tx-sender,
      latitude: latitude,
      longitude: longitude,
      location-name: location-name,
      colony-count: colony-count,
      active: true,
      registered-at: stacks-block-height
    })
    
    (map-set hive-ownership tx-sender (unwrap-panic (as-max-len? (append owner-hives hive-id) u50)))
    (var-set hive-id-nonce hive-id)
    (ok hive-id)
  )
)

;; Update hive information
(define-public (update-hive (hive-id uint) (latitude int) (longitude int) (location-name (string-ascii 100)) (colony-count uint))
  (let ((hive (unwrap! (map-get? hives hive-id) ERR-HIVE-NOT-FOUND)))
    (asserts! (is-authorized hive-id tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (and (> colony-count u0) (<= colony-count u1000)) ERR-INVALID-INPUT)
    (asserts! (and (>= latitude -90000000) (<= latitude 90000000)) ERR-INVALID-INPUT)
    (asserts! (and (>= longitude -180000000) (<= longitude 180000000)) ERR-INVALID-INPUT)
    
    (map-set hives hive-id (merge hive {
      latitude: latitude,
      longitude: longitude,
      location-name: location-name,
      colony-count: colony-count
    }))
    (ok true)
  )
)

;; Deactivate a hive
(define-public (deactivate-hive (hive-id uint))
  (let ((hive (unwrap! (map-get? hives hive-id) ERR-HIVE-NOT-FOUND)))
    (asserts! (is-authorized hive-id tx-sender) ERR-NOT-AUTHORIZED)
    (map-set hives hive-id (merge hive { active: false }))
    (ok true)
  )
)

;; Reactivate a hive
(define-public (reactivate-hive (hive-id uint))
  (let ((hive (unwrap! (map-get? hives hive-id) ERR-HIVE-NOT-FOUND)))
    (asserts! (is-authorized hive-id tx-sender) ERR-NOT-AUTHORIZED)
    (map-set hives hive-id (merge hive { active: true }))
    (ok true)
  )
)

;; Record honey production
(define-public (record-production (hive-id uint) (period (string-ascii 20)) (quantity-kg uint) (quality-grade (string-ascii 10)))
  (let
    (
      (production-id (+ (var-get production-id-nonce) u1))
      (hive (unwrap! (map-get? hives hive-id) ERR-HIVE-NOT-FOUND))
      (hive-prods (default-to (list) (map-get? hive-productions hive-id)))
    )
    (asserts! (is-authorized hive-id tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (get active hive) ERR-INVALID-INPUT)
    (asserts! (> quantity-kg u0) ERR-INVALID-INPUT)
    
    (map-set honey-production production-id {
      hive-id: hive-id,
      period: period,
      quantity-kg: quantity-kg,
      quality-grade: quality-grade,
      recorded-at: stacks-block-height,
      recorded-by: tx-sender
    })
    
    (map-set hive-productions hive-id (unwrap-panic (as-max-len? (append hive-prods production-id) u100)))
    (var-set production-id-nonce production-id)
    (ok production-id)
  )
)

;; Record health inspection
(define-public (record-inspection 
  (hive-id uint) 
  (disease-detected bool) 
  (disease-type (optional (string-ascii 50))) 
  (colony-health (string-ascii 20)) 
  (notes (string-ascii 200))
)
  (let
    (
      (inspection-id (+ (var-get inspection-id-nonce) u1))
      (hive (unwrap! (map-get? hives hive-id) ERR-HIVE-NOT-FOUND))
      (hive-insps (default-to (list) (map-get? hive-inspections hive-id)))
    )
    (asserts! (is-authorized hive-id tx-sender) ERR-NOT-AUTHORIZED)
    
    (map-set health-inspections inspection-id {
      hive-id: hive-id,
      inspector: tx-sender,
      disease-detected: disease-detected,
      disease-type: disease-type,
      colony-health: colony-health,
      notes: notes,
      inspection-date: stacks-block-height
    })
    
    (map-set hive-inspections hive-id (unwrap-panic (as-max-len? (append hive-insps inspection-id) u100)))
    (var-set inspection-id-nonce inspection-id)
    (ok inspection-id)
  )
)

;; Set steward
(define-public (set-steward (new-steward (optional principal)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set steward new-steward)
    (ok true)
  )
)

;; Read-Only Functions

;; Get hive details
(define-read-only (get-hive (hive-id uint))
  (map-get? hives hive-id)
)

;; Get all hives owned by a principal
(define-read-only (get-owner-hives (owner principal))
  (map-get? hive-ownership owner)
)

;; Get production record
(define-read-only (get-production (production-id uint))
  (map-get? honey-production production-id)
)

;; Get all production records for a hive
(define-read-only (get-hive-productions (hive-id uint))
  (map-get? hive-productions hive-id)
)

;; Get inspection record
(define-read-only (get-inspection (inspection-id uint))
  (map-get? health-inspections inspection-id)
)

;; Get all inspections for a hive
(define-read-only (get-hive-inspections (hive-id uint))
  (map-get? hive-inspections hive-id)
)

;; Get current steward
(define-read-only (get-steward)
  (var-get steward)
)

;; Get total hives registered
(define-read-only (get-total-hives)
  (var-get hive-id-nonce)
)
