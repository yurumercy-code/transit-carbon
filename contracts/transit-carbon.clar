;; Transit Carbon - Transport Carbon Ledger
;; A smart contract for tracking CO2 emissions from transportation and logistics

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-input (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-invalid-transport-mode (err u106))
(define-constant err-calculation-error (err u107))

;; Transport mode constants (emission rates in grams CO2 per ton-km)
(define-constant transport-truck u62)
(define-constant transport-rail u22)
(define-constant transport-ship u16)
(define-constant transport-air u500)

;; Data Variables
(define-data-var shipment-counter uint u0)
(define-data-var total-emissions uint u0)
(define-data-var total-offsets-purchased uint u0)
(define-data-var total-offsets-applied uint u0)

;; Data Maps

;; Shipment data structure
(define-map shipments
    { shipment-id: uint }
    {
        organization: principal,
        origin: (string-ascii 100),
        destination: (string-ascii 100),
        distance-km: uint,
        weight-tons: uint,
        transport-mode: (string-ascii 20),
        emissions-grams: uint,
        timestamp: uint,
        is-offset: bool
    }
)

;; Organization emissions tracking
(define-map organization-emissions
    { organization: principal }
    {
        total-emissions: uint,
        shipment-count: uint,
        offset-applied: uint,
        net-emissions: uint
    }
)

;; Carbon offset credits balance
(define-map offset-balances
    { organization: principal }
    {
        credits: uint,
        purchased: uint,
        applied: uint
    }
)

;; Transport mode registry (for validation)
(define-map transport-modes
    { mode: (string-ascii 20) }
    {
        emission-rate: uint,
        is-active: bool
    }
)

;; Shipment index by organization
(define-map organization-shipments
    { organization: principal, index: uint }
    { shipment-id: uint }
)

;; Organization shipment counter
(define-map organization-shipment-counter
    { organization: principal }
    { count: uint }
)

;; Initialize transport modes
(map-set transport-modes { mode: "truck" } { emission-rate: transport-truck, is-active: true })
(map-set transport-modes { mode: "rail" } { emission-rate: transport-rail, is-active: true })
(map-set transport-modes { mode: "ship" } { emission-rate: transport-ship, is-active: true })
(map-set transport-modes { mode: "air" } { emission-rate: transport-air, is-active: true })

;; Private Functions

;; Calculate CO2 emissions based on distance, weight, and transport mode
(define-private (calculate-co2-emissions (distance uint) (weight uint) (emission-rate uint))
    (let
        (
            (ton-km (* distance weight))
            (emissions (* ton-km emission-rate))
        )
        emissions
    )
)

;; Get emission rate for transport mode
(define-private (get-emission-rate-internal (mode (string-ascii 20)))
    (match (map-get? transport-modes { mode: mode })
        transport-data (ok (get emission-rate transport-data))
        (err err-invalid-transport-mode)
    )
)

;; Update organization emissions
(define-private (update-organization-emissions (org principal) (emissions uint))
    (begin
        (let
            (
                (current-data (default-to 
                    { total-emissions: u0, shipment-count: u0, offset-applied: u0, net-emissions: u0 }
                    (map-get? organization-emissions { organization: org })
                ))
                (new-total (+ (get total-emissions current-data) emissions))
                (new-count (+ (get shipment-count current-data) u1))
                (net-emissions (- new-total (get offset-applied current-data)))
            )
            (map-set organization-emissions
                { organization: org }
                {
                    total-emissions: new-total,
                    shipment-count: new-count,
                    offset-applied: (get offset-applied current-data),
                    net-emissions: net-emissions
                }
            )
        )
        true
    )
)

;; Add shipment to organization index
(define-private (add-shipment-to-organization (org principal) (shipment-id uint))
    (begin
        (let
            (
                (current-count (default-to { count: u0 } 
                    (map-get? organization-shipment-counter { organization: org })))
                (new-count (+ (get count current-count) u1))
            )
            (map-set organization-shipments 
                { organization: org, index: (get count current-count) }
                { shipment-id: shipment-id }
            )
            (map-set organization-shipment-counter
                { organization: org }
                { count: new-count }
            )
        )
        true
    )
)

;; Public Functions

;; Register a new shipment and calculate emissions
(define-public (register-shipment 
    (origin (string-ascii 100))
    (destination (string-ascii 100))
    (distance-km uint)
    (weight-tons uint)
    (transport-mode (string-ascii 20))
)
    (let
        (
            (shipment-id (+ (var-get shipment-counter) u1))
            (emission-rate-result (get-emission-rate-internal transport-mode))
        )
        (asserts! (> distance-km u0) err-invalid-input)
        (asserts! (> weight-tons u0) err-invalid-input)
        
        (match emission-rate-result
            emission-rate
            (let
                (
                    (emissions (calculate-co2-emissions distance-km weight-tons emission-rate))
                )
                (begin
                    (map-set shipments
                        { shipment-id: shipment-id }
                        {
                            organization: tx-sender,
                            origin: origin,
                            destination: destination,
                            distance-km: distance-km,
                            weight-tons: weight-tons,
                            transport-mode: transport-mode,
                            emissions-grams: emissions,
                            timestamp: stacks-block-height,
                            is-offset: false
                        }
                    )
                    (var-set shipment-counter shipment-id)
                    (var-set total-emissions (+ (var-get total-emissions) emissions))
                    (update-organization-emissions tx-sender emissions)
                    (add-shipment-to-organization tx-sender shipment-id)
                    (ok shipment-id)
                )
            )
            error-val err-invalid-transport-mode
        )
    )
)

;; Purchase carbon offset credits (in grams of CO2)
(define-public (purchase-offset (credits uint))
    (let
        (
            (current-balance (default-to 
                { credits: u0, purchased: u0, applied: u0 }
                (map-get? offset-balances { organization: tx-sender })
            ))
        )
        (asserts! (> credits u0) err-invalid-input)
        
        (map-set offset-balances
            { organization: tx-sender }
            {
                credits: (+ (get credits current-balance) credits),
                purchased: (+ (get purchased current-balance) credits),
                applied: (get applied current-balance)
            }
        )
        (var-set total-offsets-purchased (+ (var-get total-offsets-purchased) credits))
        (ok true)
    )
)

;; Apply offset credits to reduce emissions
(define-public (apply-offset (amount uint))
    (let
        (
            (offset-balance (default-to 
                { credits: u0, purchased: u0, applied: u0 }
                (map-get? offset-balances { organization: tx-sender })
            ))
            (org-emissions (default-to
                { total-emissions: u0, shipment-count: u0, offset-applied: u0, net-emissions: u0 }
                (map-get? organization-emissions { organization: tx-sender })
            ))
        )
        (asserts! (>= (get credits offset-balance) amount) err-insufficient-balance)
        (asserts! (> amount u0) err-invalid-input)
        
        (map-set offset-balances
            { organization: tx-sender }
            {
                credits: (- (get credits offset-balance) amount),
                purchased: (get purchased offset-balance),
                applied: (+ (get applied offset-balance) amount)
            }
        )
        
        (let
            (
                (new-offset-applied (+ (get offset-applied org-emissions) amount))
                (new-net-emissions (- (get total-emissions org-emissions) new-offset-applied))
            )
            (map-set organization-emissions
                { organization: tx-sender }
                {
                    total-emissions: (get total-emissions org-emissions),
                    shipment-count: (get shipment-count org-emissions),
                    offset-applied: new-offset-applied,
                    net-emissions: new-net-emissions
                }
            )
        )
        
        (var-set total-offsets-applied (+ (var-get total-offsets-applied) amount))
        (ok true)
    )
)

;; Update shipment offset status
(define-public (mark-shipment-offset (shipment-id uint))
    (let
        (
            (shipment-data (unwrap! (map-get? shipments { shipment-id: shipment-id }) err-not-found))
        )
        (asserts! (is-eq (get organization shipment-data) tx-sender) err-unauthorized)
        (asserts! (not (get is-offset shipment-data)) err-already-exists)
        
        (map-set shipments
            { shipment-id: shipment-id }
            (merge shipment-data { is-offset: true })
        )
        (ok true)
    )
)

;; Read-Only Functions

;; Get shipment details
(define-read-only (get-shipment (shipment-id uint))
    (ok (map-get? shipments { shipment-id: shipment-id }))
)

;; Get organization emissions
(define-read-only (get-organization-emissions (organization principal))
    (ok (map-get? organization-emissions { organization: organization }))
)

;; Get offset balance for an organization
(define-read-only (get-offset-balance (organization principal))
    (ok (map-get? offset-balances { organization: organization }))
)

;; Get total shipment count
(define-read-only (get-shipment-count)
    (ok (var-get shipment-counter))
)

;; Get total emissions tracked
(define-read-only (get-total-emissions)
    (ok (var-get total-emissions))
)

;; Get emission rate for a transport mode
(define-read-only (get-emission-rate (mode (string-ascii 20)))
    (ok (map-get? transport-modes { mode: mode }))
)

;; Get organization shipment by index
(define-read-only (get-organization-shipment (organization principal) (index uint))
    (ok (map-get? organization-shipments { organization: organization, index: index }))
)

;; Get organization shipment count
(define-read-only (get-organization-shipment-count (organization principal))
    (ok (map-get? organization-shipment-counter { organization: organization }))
)

;; Get total offsets purchased globally
(define-read-only (get-total-offsets-purchased)
    (ok (var-get total-offsets-purchased))
)

;; Get total offsets applied globally
(define-read-only (get-total-offsets-applied)
    (ok (var-get total-offsets-applied))
)

;; Calculate emissions for given parameters (preview)
(define-read-only (preview-emissions (distance-km uint) (weight-tons uint) (transport-mode (string-ascii 20)))
    (match (get-emission-rate-internal transport-mode)
        emission-rate (ok (calculate-co2-emissions distance-km weight-tons emission-rate))
        error-val (err err-invalid-transport-mode)
    )
)

