;; title: honey-marketplace
;; version: 1.0.0
;; summary: Marketplace for direct honey sales, equipment sharing, and disease alerts
;; description: Facilitates peer-to-peer honey transactions, cooperative equipment cost sharing, and disease tracking

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-LISTING-NOT-FOUND (err u201))
(define-constant ERR-INVALID-INPUT (err u202))
(define-constant ERR-INSUFFICIENT-QUANTITY (err u203))
(define-constant ERR-LISTING-INACTIVE (err u204))
(define-constant ERR-EQUIPMENT-NOT-FOUND (err u205))
(define-constant ERR-ALERT-NOT-FOUND (err u206))
(define-constant ERR-ALREADY-CONTRIBUTED (err u207))

;; Data Variables
(define-data-var listing-id-nonce uint u0)
(define-data-var equipment-id-nonce uint u0)
(define-data-var alert-id-nonce uint u0)
(define-data-var sale-id-nonce uint u0)

;; Data Maps

;; Honey listings for direct sales
(define-map honey-listings
  uint
  {
    seller: principal,
    quantity-kg: uint,
    unit-price-ustx: uint,
    quality-grade: (string-ascii 10),
    description: (string-ascii 200),
    active: bool,
    created-at: uint,
    sold-quantity: uint
  }
)

(define-map seller-listings principal (list 50 uint))

;; Sales records
(define-map sales
  uint
  {
    listing-id: uint,
    buyer: principal,
    seller: principal,
    quantity-kg: uint,
    total-price-ustx: uint,
    sale-date: uint
  }
)

(define-map listing-sales uint (list 100 uint))

;; Equipment cost sharing
(define-map equipment-pools
  uint
  {
    initiator: principal,
    equipment-name: (string-ascii 100),
    total-cost-ustx: uint,
    participants-count: uint,
    cost-per-participant: uint,
    description: (string-ascii 200),
    active: bool,
    created-at: uint
  }
)

(define-map equipment-contributions
  { equipment-id: uint, participant: principal }
  {
    amount-ustx: uint,
    contributed-at: uint,
    paid: bool
  }
)

(define-map equipment-participants uint (list 50 principal))

;; Disease alerts
(define-map disease-alerts
  uint
  {
    reporter: principal,
    disease-name: (string-ascii 50),
    severity: (string-ascii 20),
    region: (string-ascii 100),
    description: (string-ascii 300),
    reported-at: uint,
    active: bool
  }
)

(define-map regional-alerts (string-ascii 100) (list 100 uint))

;; Private Functions

(define-private (is-listing-owner (listing-id uint) (caller principal))
  (let ((listing (unwrap! (map-get? honey-listings listing-id) false)))
    (is-eq caller (get seller listing))
  )
)

(define-private (is-equipment-initiator (equipment-id uint) (caller principal))
  (let ((equipment (unwrap! (map-get? equipment-pools equipment-id) false)))
    (is-eq caller (get initiator equipment))
  )
)

;; Public Functions

;; Create honey listing
(define-public (create-listing (quantity-kg uint) (unit-price-ustx uint) (quality-grade (string-ascii 10)) (description (string-ascii 200)))
  (let
    (
      (listing-id (+ (var-get listing-id-nonce) u1))
      (seller-lists (default-to (list) (map-get? seller-listings tx-sender)))
    )
    (asserts! (> quantity-kg u0) ERR-INVALID-INPUT)
    (asserts! (> unit-price-ustx u0) ERR-INVALID-INPUT)
    
    (map-set honey-listings listing-id {
      seller: tx-sender,
      quantity-kg: quantity-kg,
      unit-price-ustx: unit-price-ustx,
      quality-grade: quality-grade,
      description: description,
      active: true,
      created-at: stacks-block-height,
      sold-quantity: u0
    })
    
    (map-set seller-listings tx-sender (unwrap-panic (as-max-len? (append seller-lists listing-id) u50)))
    (var-set listing-id-nonce listing-id)
    (ok listing-id)
  )
)

;; Update listing
(define-public (update-listing (listing-id uint) (quantity-kg uint) (unit-price-ustx uint) (description (string-ascii 200)))
  (let ((listing (unwrap! (map-get? honey-listings listing-id) ERR-LISTING-NOT-FOUND)))
    (asserts! (is-listing-owner listing-id tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> quantity-kg u0) ERR-INVALID-INPUT)
    (asserts! (> unit-price-ustx u0) ERR-INVALID-INPUT)
    
    (map-set honey-listings listing-id (merge listing {
      quantity-kg: quantity-kg,
      unit-price-ustx: unit-price-ustx,
      description: description
    }))
    (ok true)
  )
)

;; Deactivate listing
(define-public (deactivate-listing (listing-id uint))
  (let ((listing (unwrap! (map-get? honey-listings listing-id) ERR-LISTING-NOT-FOUND)))
    (asserts! (is-listing-owner listing-id tx-sender) ERR-NOT-AUTHORIZED)
    (map-set honey-listings listing-id (merge listing { active: false }))
    (ok true)
  )
)

;; Reactivate listing
(define-public (reactivate-listing (listing-id uint))
  (let ((listing (unwrap! (map-get? honey-listings listing-id) ERR-LISTING-NOT-FOUND)))
    (asserts! (is-listing-owner listing-id tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (< (get sold-quantity listing) (get quantity-kg listing)) ERR-INVALID-INPUT)
    (map-set honey-listings listing-id (merge listing { active: true }))
    (ok true)
  )
)

;; Record a sale
(define-public (record-sale (listing-id uint) (quantity-kg uint))
  (let
    (
      (sale-id (+ (var-get sale-id-nonce) u1))
      (listing (unwrap! (map-get? honey-listings listing-id) ERR-LISTING-NOT-FOUND))
      (available-quantity (- (get quantity-kg listing) (get sold-quantity listing)))
      (total-price (* quantity-kg (get unit-price-ustx listing)))
      (listing-sale-records (default-to (list) (map-get? listing-sales listing-id)))
      (new-sold-quantity (+ (get sold-quantity listing) quantity-kg))
    )
    (asserts! (get active listing) ERR-LISTING-INACTIVE)
    (asserts! (> quantity-kg u0) ERR-INVALID-INPUT)
    (asserts! (<= quantity-kg available-quantity) ERR-INSUFFICIENT-QUANTITY)
    
    ;; Record the sale
    (map-set sales sale-id {
      listing-id: listing-id,
      buyer: tx-sender,
      seller: (get seller listing),
      quantity-kg: quantity-kg,
      total-price-ustx: total-price,
      sale-date: stacks-block-height
    })
    
    ;; Update listing sold quantity
    (map-set honey-listings listing-id (merge listing {
      sold-quantity: new-sold-quantity,
      active: (< new-sold-quantity (get quantity-kg listing))
    }))
    
    (map-set listing-sales listing-id (unwrap-panic (as-max-len? (append listing-sale-records sale-id) u100)))
    (var-set sale-id-nonce sale-id)
    (ok sale-id)
  )
)

;; Create equipment pool
(define-public (create-equipment-pool 
  (equipment-name (string-ascii 100)) 
  (total-cost-ustx uint) 
  (participants-count uint) 
  (description (string-ascii 200))
)
  (let
    (
      (equipment-id (+ (var-get equipment-id-nonce) u1))
      (cost-per-participant (/ total-cost-ustx participants-count))
    )
    (asserts! (> total-cost-ustx u0) ERR-INVALID-INPUT)
    (asserts! (and (> participants-count u1) (<= participants-count u50)) ERR-INVALID-INPUT)
    
    (map-set equipment-pools equipment-id {
      initiator: tx-sender,
      equipment-name: equipment-name,
      total-cost-ustx: total-cost-ustx,
      participants-count: participants-count,
      cost-per-participant: cost-per-participant,
      description: description,
      active: true,
      created-at: stacks-block-height
    })
    
    (var-set equipment-id-nonce equipment-id)
    (ok equipment-id)
  )
)

;; Join equipment pool
(define-public (join-equipment-pool (equipment-id uint))
  (let
    (
      (equipment (unwrap! (map-get? equipment-pools equipment-id) ERR-EQUIPMENT-NOT-FOUND))
      (participants (default-to (list) (map-get? equipment-participants equipment-id)))
      (contribution-key { equipment-id: equipment-id, participant: tx-sender })
    )
    (asserts! (get active equipment) ERR-LISTING-INACTIVE)
    (asserts! (is-none (map-get? equipment-contributions contribution-key)) ERR-ALREADY-CONTRIBUTED)
    (asserts! (< (len participants) (get participants-count equipment)) ERR-INVALID-INPUT)
    
    (map-set equipment-contributions contribution-key {
      amount-ustx: (get cost-per-participant equipment),
      contributed-at: stacks-block-height,
      paid: false
    })
    
    (map-set equipment-participants equipment-id (unwrap-panic (as-max-len? (append participants tx-sender) u50)))
    (ok true)
  )
)

;; Mark contribution as paid
(define-public (mark-contribution-paid (equipment-id uint) (participant principal))
  (let
    (
      (equipment (unwrap! (map-get? equipment-pools equipment-id) ERR-EQUIPMENT-NOT-FOUND))
      (contribution-key { equipment-id: equipment-id, participant: participant })
      (contribution (unwrap! (map-get? equipment-contributions contribution-key) ERR-INVALID-INPUT))
    )
    (asserts! (is-equipment-initiator equipment-id tx-sender) ERR-NOT-AUTHORIZED)
    
    (map-set equipment-contributions contribution-key (merge contribution { paid: true }))
    (ok true)
  )
)

;; Close equipment pool
(define-public (close-equipment-pool (equipment-id uint))
  (let ((equipment (unwrap! (map-get? equipment-pools equipment-id) ERR-EQUIPMENT-NOT-FOUND)))
    (asserts! (is-equipment-initiator equipment-id tx-sender) ERR-NOT-AUTHORIZED)
    (map-set equipment-pools equipment-id (merge equipment { active: false }))
    (ok true)
  )
)

;; Create disease alert
(define-public (create-disease-alert 
  (disease-name (string-ascii 50)) 
  (severity (string-ascii 20)) 
  (region (string-ascii 100)) 
  (description (string-ascii 300))
)
  (let
    (
      (alert-id (+ (var-get alert-id-nonce) u1))
      (region-alerts (default-to (list) (map-get? regional-alerts region)))
    )
    (map-set disease-alerts alert-id {
      reporter: tx-sender,
      disease-name: disease-name,
      severity: severity,
      region: region,
      description: description,
      reported-at: stacks-block-height,
      active: true
    })
    
    (map-set regional-alerts region (unwrap-panic (as-max-len? (append region-alerts alert-id) u100)))
    (var-set alert-id-nonce alert-id)
    (ok alert-id)
  )
)

;; Deactivate disease alert
(define-public (deactivate-alert (alert-id uint))
  (let ((alert (unwrap! (map-get? disease-alerts alert-id) ERR-ALERT-NOT-FOUND)))
    (asserts! (or (is-eq tx-sender (get reporter alert)) (is-eq tx-sender CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)
    (map-set disease-alerts alert-id (merge alert { active: false }))
    (ok true)
  )
)

;; Read-Only Functions

;; Get listing details
(define-read-only (get-listing (listing-id uint))
  (map-get? honey-listings listing-id)
)

;; Get seller listings
(define-read-only (get-seller-listings (seller principal))
  (map-get? seller-listings seller)
)

;; Get sale details
(define-read-only (get-sale (sale-id uint))
  (map-get? sales sale-id)
)

;; Get listing sales
(define-read-only (get-listing-sales (listing-id uint))
  (map-get? listing-sales listing-id)
)

;; Get equipment pool details
(define-read-only (get-equipment-pool (equipment-id uint))
  (map-get? equipment-pools equipment-id)
)

;; Get equipment contribution
(define-read-only (get-contribution (equipment-id uint) (participant principal))
  (map-get? equipment-contributions { equipment-id: equipment-id, participant: participant })
)

;; Get equipment participants
(define-read-only (get-equipment-participants (equipment-id uint))
  (map-get? equipment-participants equipment-id)
)

;; Get disease alert
(define-read-only (get-disease-alert (alert-id uint))
  (map-get? disease-alerts alert-id)
)

;; Get regional alerts
(define-read-only (get-regional-alerts (region (string-ascii 100)))
  (map-get? regional-alerts region)
)

;; Get total listings
(define-read-only (get-total-listings)
  (var-get listing-id-nonce)
)

;; Get total equipment pools
(define-read-only (get-total-equipment-pools)
  (var-get equipment-id-nonce)
)

;; Get total alerts
(define-read-only (get-total-alerts)
  (var-get alert-id-nonce)
)
