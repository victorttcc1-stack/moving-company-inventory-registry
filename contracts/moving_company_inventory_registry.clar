;; title: moving_company_inventory_registry
;; version: 1.0.0
;; summary: Smart contract for Moving Company Inventory Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-ITEM u400)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INSUFFICIENT-QUANTITY u402)

(define-constant CONTRACT-OWNER tx-sender)

(define-map inventory-items
  { item-id: uint }
  { name: (string-ascii 100), quantity: uint, location: (string-ascii 50), weight-lbs: uint, created-at: uint }
)

(define-map shipment-registry
  { shipment-id: uint }
  { origin: (string-ascii 50), destination: (string-ascii 50), items-count: uint, total-weight: uint, status: (string-ascii 20), created-at: uint }
)

(define-map shipment-items
  { shipment-id: uint, item-index: uint }
  { item-id: uint, quantity-shipped: uint }
)

(define-data-var next-item-id uint u1)
(define-data-var next-shipment-id uint u1)

(define-public (register-inventory-item (name (string-ascii 100)) (quantity uint) (location (string-ascii 50)) (weight-lbs uint))
  (let ((item-id (var-get next-item-id)))
    (if (> quantity u0)
      (begin
        (map-set inventory-items
          { item-id: item-id }
          { name: name, quantity: quantity, location: location, weight-lbs: weight-lbs, created-at: burn-block-height }
        )
        (var-set next-item-id (+ item-id u1))
        (ok item-id)
      )
      (err ERR-INVALID-ITEM)
    )
  )
)

(define-public (update-inventory-quantity (item-id uint) (new-quantity uint))
  (let ((item (map-get? inventory-items { item-id: item-id })))
    (match item
      item-data
        (begin
          (map-set inventory-items
            { item-id: item-id }
            { name: (get name item-data), quantity: new-quantity, location: (get location item-data), weight-lbs: (get weight-lbs item-data), created-at: (get created-at item-data) }
          )
          (ok new-quantity)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (create-shipment (origin (string-ascii 50)) (destination (string-ascii 50)))
  (let ((shipment-id (var-get next-shipment-id)))
    (begin
      (map-set shipment-registry
        { shipment-id: shipment-id }
        { origin: origin, destination: destination, items-count: u0, total-weight: u0, status: "pending", created-at: burn-block-height }
      )
      (var-set next-shipment-id (+ shipment-id u1))
      (ok shipment-id)
    )
  )
)

(define-public (add-item-to-shipment (shipment-id uint) (item-id uint) (quantity-shipped uint))
  (let ((shipment (map-get? shipment-registry { shipment-id: shipment-id }))
        (item (map-get? inventory-items { item-id: item-id })))
    (match shipment
      shipment-data
        (match item
          item-data
            (if (<= quantity-shipped (get quantity item-data))
              (begin
                (map-set shipment-items
                  { shipment-id: shipment-id, item-index: (get items-count shipment-data) }
                  { item-id: item-id, quantity-shipped: quantity-shipped }
                )
                (map-set shipment-registry
                  { shipment-id: shipment-id }
                  { origin: (get origin shipment-data), destination: (get destination shipment-data), items-count: (+ (get items-count shipment-data) u1), total-weight: (+ (get total-weight shipment-data) (get weight-lbs item-data)), status: (get status shipment-data), created-at: (get created-at shipment-data) }
                )
                (ok true)
              )
              (err ERR-INSUFFICIENT-QUANTITY)
            )
          (err ERR-NOT-FOUND)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (mark-shipment-completed (shipment-id uint))
  (let ((shipment (map-get? shipment-registry { shipment-id: shipment-id })))
    (match shipment
      shipment-data
        (begin
          (map-set shipment-registry
            { shipment-id: shipment-id }
            { origin: (get origin shipment-data), destination: (get destination shipment-data), items-count: (get items-count shipment-data), total-weight: (get total-weight shipment-data), status: "completed", created-at: (get created-at shipment-data) }
          )
          (ok true)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-inventory-item (item-id uint))
  (map-get? inventory-items { item-id: item-id })
)

(define-read-only (get-shipment (shipment-id uint))
  (map-get? shipment-registry { shipment-id: shipment-id })
)

(define-read-only (get-shipment-item (shipment-id uint) (item-index uint))
  (map-get? shipment-items { shipment-id: shipment-id, item-index: item-index })
)
