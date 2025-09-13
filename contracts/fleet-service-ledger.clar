;; fleet-service-ledger.clar
;;
;; This contract provides a decentralized and immutable ledger for tracking vehicle maintenance
;; and service history. Fleet managers can register vehicles and log service records, creating a
;; transparent and verifiable history for each asset.

;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Constants and Errors ;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u300))
(define-constant ERR-VEHICLE-NOT-FOUND (err u301))
(define-constant ERR-ALREADY-REGISTERED (err u302))
(define-constant ERR-INVALID-ODOMETER (err u303))
(define-constant ERR-SERVICE-TYPE-TOO-LONG (err u304))
(define-constant ERR-NOTES-TOO-LONG (err u305))
(define-constant ERR-NO-RECORDS-FOUND (err u306))
(define-constant ERR-INVALID-VIN (err u307))

;;;;;;;;;;;;;;;;;;
;; Data Structures ;;
;;;;;;;;;;;;;;;;;;

;; A non-fungible token representing ownership of a vehicle's record
(define-non-fungible-token vehicle-record-nft uint)

;; Map from VIN (Vehicle Identification Number) to internal vehicle ID
(define-map vin-to-id (string-ascii 17) uint)

;; Map for core vehicle details
(define-map vehicles uint {
  vin: (string-ascii 17),
  owner: principal,
  make: (string-ascii 64),
  model: (string-ascii 64),
  year: uint,
  last-odometer: uint,
  record-count: uint
})

;; Map for detailed service records
(define-map service-records { vehicle-id: uint, record-index: uint } {
  service-date-block: uint,
  odometer: uint,
  service-type: (string-utf8 128),
  service-provider: principal,
  notes: (string-utf8 512)
})

;;;;;;;;;;;;;;;;;;
;; State Variables ;;
;;;;;;;;;;;;;;;;;;

(define-data-var last-vehicle-id uint u0)

;;;;;;;;;;;;;;;;;;;;
;; Public Functions ;;
;;;;;;;;;;;;;;;;;;;;

;; @desc Registers a new vehicle in the ledger
;; @param vin: The 17-character Vehicle Identification Number
;; @param make: The manufacturer of the vehicle
;; @param model: The model of the vehicle
;; @param year: The manufacturing year
;; @param initial-odometer: The current odometer reading
;; @returns (response uint (err uint))
(define-public (register-vehicle (vin (string-ascii 17)) (make (string-ascii 64)) (model (string-ascii 64)) (year uint) (initial-odometer uint))
  (begin
    (asserts! (is-eq (len vin) u17) ERR-INVALID-VIN)
    (asserts! (is-none (map-get? vin-to-id vin)) ERR-ALREADY-REGISTERED)

    (let ((new-id (+ (var-get last-vehicle-id) u1)))
      (try! (nft-mint? vehicle-record-nft new-id tx-sender))
      (map-set vin-to-id vin new-id)
      (map-set vehicles new-id {
        vin: vin,
        owner: tx-sender,
        make: make,
        model: model,
        year: year,
        last-odometer: initial-odometer,
        record-count: u0
      })
      (var-set last-vehicle-id new-id)
      (print { action: "register-vehicle", id: new-id, owner: tx-sender, vin: vin })
      (ok new-id)
    )
  )
)

;; @desc Adds a new service record for a registered vehicle
;; @param vehicle-id: The internal ID of the vehicle
;; @param odometer: The odometer reading at the time of service
;; @param service-type: A description of the service performed
;; @param notes: Additional details about the service
;; @returns (response bool (err uint))
(define-public (add-service-record (vehicle-id uint) (odometer uint) (service-type (string-utf8 128)) (notes (string-utf8 512)))
  (let ((vehicle (unwrap! (map-get? vehicles vehicle-id) ERR-VEHICLE-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get owner vehicle)) ERR-UNAUTHORIZED)
    (asserts! (>= odometer (get last-odometer vehicle)) ERR-INVALID-ODOMETER)
    (asserts! (<= (len service-type) u128) ERR-SERVICE-TYPE-TOO-LONG)
    (asserts! (<= (len notes) u512) ERR-NOTES-TOO-LONG)

    (let ((new-record-index (+ (get record-count vehicle) u1)))
      (map-set service-records { vehicle-id: vehicle-id, record-index: new-record-index } {
        service-date-block: (get-block-info 'burn-block-height u0),
        odometer: odometer,
        service-type: service-type,
        service-provider: tx-sender,
        notes: notes
      })
      (map-set vehicles vehicle-id (merge vehicle {
        last-odometer: odometer,
        record-count: new-record-index
      }))
      (print { action: "add-service-record", vehicle-id: vehicle-id, record-index: new-record-index })
      (ok true)
    )
  )
)

;; @desc Transfers ownership of a vehicle's record to a new principal
;; @param vehicle-id: The ID of the vehicle record to transfer
;; @param new-owner: The principal of the new owner
;; @returns (response bool (err uint))
(define-public (transfer-vehicle-ownership (vehicle-id uint) (new-owner principal))
  (let ((current-owner (unwrap! (nft-get-owner? vehicle-record-nft vehicle-id) ERR-VEHICLE-NOT-FOUND)))
    (asserts! (is-eq tx-sender current-owner) ERR-UNAUTHORIZED)

    (try! (nft-transfer? vehicle-record-nft vehicle-id tx-sender new-owner))
    (map-set vehicles vehicle-id (merge (unwrap! (map-get? vehicles vehicle-id) ERR-VEHICLE-NOT-FOUND) { owner: new-owner }))
    (print { action: "transfer-ownership", vehicle-id: vehicle-id, from: tx-sender, to: new-owner })
    (ok true)
  )
)

;;;;;;;;;;;;;;;;;;;
;; Read-Only Functions ;;
;;;;;;;;;;;;;;;;;;;

;; @desc Retrieves the details for a specific vehicle
;; @param vehicle-id: The internal ID of the vehicle
;; @returns (optional (tuple ...))
(define-read-only (get-vehicle-details (vehicle-id uint))
  (map-get? vehicles vehicle-id)
)

;; @desc Retrieves a specific service record for a vehicle
;; @param vehicle-id: The internal ID of the vehicle
;; @param record-index: The index of the service record
;; @returns (optional (tuple ...))
(define-read-only (get-service-record (vehicle-id uint) (record-index uint))
  (map-get? service-records { vehicle-id: vehicle-id, record-index: record-index })
)

;; @desc Retrieves the vehicle ID associated with a VIN
;; @param vin: The Vehicle Identification Number
;; @returns (optional uint)
(define-read-only (get-id-for-vin (vin (string-ascii 17)))
  (map-get? vin-to-id vin)
)

;; @desc Get the owner of a vehicle record NFT
;; @param vehicle-id: The ID of the vehicle record
;; @returns (optional principal)
(define-read-only (get-vehicle-owner (vehicle-id uint))
    (nft-get-owner? vehicle-record-nft vehicle-id)
)