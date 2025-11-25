;; GarageVault - Secure NFT Vehicle Storage Platform
;; A platform for managing multiple NFT vehicles per player with inventory tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-vehicle (err u104))
(define-constant err-garage-full (err u105))

;; Maximum vehicles per garage
(define-constant max-vehicles-per-garage u50)

;; Data Variables
(define-data-var platform-fee uint u0)
(define-data-var total-garages uint u0)
(define-data-var total-vehicles uint u0)

;; Vehicle Data Structure
(define-map vehicles
  { vehicle-id: uint }
  {
    owner: principal,
    vehicle-type: (string-ascii 50),
    model: (string-ascii 100),
    rarity: (string-ascii 20),
    power: uint,
    created-at: uint
  }
)

;; Garage Inventory - tracks which vehicles are in which garage
(define-map garage-inventory
  { owner: principal, slot: uint }
  { vehicle-id: uint }
)

;; Vehicle count per owner
(define-map owner-vehicle-count
  { owner: principal }
  { count: uint }
)

;; Vehicle ownership index for lookups
(define-map vehicle-owner-index
  { vehicle-id: uint }
  { owner: principal, slot: uint }
)

;; Read-only functions

(define-read-only (get-vehicle (vehicle-id uint))
  (map-get? vehicles { vehicle-id: vehicle-id })
)

(define-read-only (get-vehicle-in-slot (owner principal) (slot uint))
  (map-get? garage-inventory { owner: owner, slot: slot })
)

(define-read-only (get-owner-vehicle-count (owner principal))
  (default-to 
    { count: u0 }
    (map-get? owner-vehicle-count { owner: owner })
  )
)

(define-read-only (get-total-vehicles)
  (var-get total-vehicles)
)

(define-read-only (get-total-garages)
  (var-get total-garages)
)

(define-read-only (get-platform-fee)
  (var-get platform-fee)
)

(define-read-only (is-vehicle-owner (vehicle-id uint) (caller principal))
  (match (map-get? vehicles { vehicle-id: vehicle-id })
    vehicle (is-eq (get owner vehicle) caller)
    false
  )
)

;; Private functions

(define-private (find-empty-slot (owner principal))
  (let
    (
      (current-count (get count (get-owner-vehicle-count owner)))
    )
    (if (< current-count max-vehicles-per-garage)
      (ok current-count)
      err-garage-full
    )
  )
)

;; Public functions

(define-public (mint-vehicle 
  (vehicle-type (string-ascii 50))
  (model (string-ascii 100))
  (rarity (string-ascii 20))
  (power uint)
)
  (let
    (
      (new-vehicle-id (+ (var-get total-vehicles) u1))
      (empty-slot (try! (find-empty-slot tx-sender)))
      (current-count (get count (get-owner-vehicle-count tx-sender)))
    )
    ;; Create the vehicle
    (map-set vehicles
      { vehicle-id: new-vehicle-id }
      {
        owner: tx-sender,
        vehicle-type: vehicle-type,
        model: model,
        rarity: rarity,
        power: power,
        created-at: stacks-block-height
      }
    )
    
    ;; Add to garage inventory
    (map-set garage-inventory
      { owner: tx-sender, slot: empty-slot }
      { vehicle-id: new-vehicle-id }
    )
    
    ;; Update vehicle owner index
    (map-set vehicle-owner-index
      { vehicle-id: new-vehicle-id }
      { owner: tx-sender, slot: empty-slot }
    )
    
    ;; Update owner vehicle count
    (map-set owner-vehicle-count
      { owner: tx-sender }
      { count: (+ current-count u1) }
    )
    
    ;; Update totals
    (var-set total-vehicles new-vehicle-id)
    (if (is-eq current-count u0)
      (var-set total-garages (+ (var-get total-garages) u1))
      true
    )
    
    (ok new-vehicle-id)
  )
)

(define-public (transfer-vehicle (vehicle-id uint) (recipient principal))
  (let
    (
      (vehicle-data (unwrap! (map-get? vehicles { vehicle-id: vehicle-id }) err-not-found))
      (owner-index (unwrap! (map-get? vehicle-owner-index { vehicle-id: vehicle-id }) err-not-found))
      (sender-count (get count (get-owner-vehicle-count tx-sender)))
      (recipient-slot (try! (find-empty-slot recipient)))
      (recipient-count (get count (get-owner-vehicle-count recipient)))
    )
    ;; Check ownership
    (asserts! (is-eq (get owner vehicle-data) tx-sender) err-unauthorized)
    
    ;; Remove from sender's garage
    (map-delete garage-inventory
      { owner: tx-sender, slot: (get slot owner-index) }
    )
    
    ;; Update sender's vehicle count
    (map-set owner-vehicle-count
      { owner: tx-sender }
      { count: (- sender-count u1) }
    )
    
    ;; Add to recipient's garage
    (map-set garage-inventory
      { owner: recipient, slot: recipient-slot }
      { vehicle-id: vehicle-id }
    )
    
    ;; Update recipient's vehicle count
    (map-set owner-vehicle-count
      { owner: recipient }
      { count: (+ recipient-count u1) }
    )
    
    ;; Update vehicle owner
    (map-set vehicles
      { vehicle-id: vehicle-id }
      (merge vehicle-data { owner: recipient })
    )
    
    ;; Update vehicle owner index
    (map-set vehicle-owner-index
      { vehicle-id: vehicle-id }
      { owner: recipient, slot: recipient-slot }
    )
    
    ;; Update garage count if needed
    (if (is-eq recipient-count u0)
      (var-set total-garages (+ (var-get total-garages) u1))
      true
    )
    
    (ok true)
  )
)

(define-public (upgrade-vehicle-power (vehicle-id uint) (additional-power uint))
  (let
    (
      (vehicle-data (unwrap! (map-get? vehicles { vehicle-id: vehicle-id }) err-not-found))
    )
    ;; Check ownership
    (asserts! (is-eq (get owner vehicle-data) tx-sender) err-unauthorized)
    
    ;; Update vehicle power
    (map-set vehicles
      { vehicle-id: vehicle-id }
      (merge vehicle-data { power: (+ (get power vehicle-data) additional-power) })
    )
    
    (ok true)
  )
)

(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set platform-fee new-fee)
    (ok true)
  )
)

;; Burn vehicle (remove from circulation)
(define-public (burn-vehicle (vehicle-id uint))
  (let
    (
      (vehicle-data (unwrap! (map-get? vehicles { vehicle-id: vehicle-id }) err-not-found))
      (owner-index (unwrap! (map-get? vehicle-owner-index { vehicle-id: vehicle-id }) err-not-found))
      (current-count (get count (get-owner-vehicle-count tx-sender)))
    )
    ;; Check ownership
    (asserts! (is-eq (get owner vehicle-data) tx-sender) err-unauthorized)
    
    ;; Remove from garage inventory
    (map-delete garage-inventory
      { owner: tx-sender, slot: (get slot owner-index) }
    )
    
    ;; Remove vehicle
    (map-delete vehicles { vehicle-id: vehicle-id })
    
    ;; Remove from owner index
    (map-delete vehicle-owner-index { vehicle-id: vehicle-id })
    
    ;; Update owner vehicle count
    (map-set owner-vehicle-count
      { owner: tx-sender }
      { count: (- current-count u1) }
    )
    
    (ok true)
  )
)