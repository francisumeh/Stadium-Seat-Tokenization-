;; Stadium Seat Tokenization Contract
;; Implements SIP-009 NFT Standard with enhanced features

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-token-exists (err u102))
(define-constant err-token-not-found (err u103))
(define-constant err-listing-not-found (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-transfer-failed (err u106))
(define-constant err-not-for-sale (err u107))
(define-constant err-invalid-price (err u108))
(define-constant err-seat-occupied (err u109))
(define-constant err-event-not-found (err u110))
(define-constant err-unauthorized (err u111))
(define-constant err-invalid-recipient (err u112))
(define-constant err-invalid-input (err u113))

;; Data Variables
(define-data-var last-token-id uint u0)
(define-data-var contract-uri (string-utf8 256) u"https://stadium-nft.io/metadata/")
(define-data-var royalty-percent uint u5)

;; Data Maps
(define-map token-owners uint principal)
(define-map token-metadata uint {
    section: (string-ascii 10),
    row: uint,
    seat-number: uint,
    event-id: uint,
    tier: (string-ascii 20)
})

(define-map events uint {
    name: (string-utf8 100),
    date: uint,
    venue: (string-utf8 100),
    active: bool
})

(define-map listings uint {
    price: uint,
    seller: principal,
    for-sale: bool
})

(define-map operator-approvals {owner: principal, operator: principal} bool)
(define-map token-uris uint (string-utf8 256))
(define-map owner-token-count principal uint)

;; SIP-009 Trait Implementation
(define-read-only (get-last-token-id)
    (ok (var-get last-token-id))
)

(define-read-only (get-token-uri (token-id uint))
    (ok (map-get? token-uris token-id))
)

(define-read-only (get-owner (token-id uint))
    (ok (map-get? token-owners token-id))
)

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
    (let ((owner (unwrap! (map-get? token-owners token-id) err-token-not-found)))
        (asserts! (is-eq tx-sender sender) err-unauthorized)
        (asserts! (is-eq owner sender) err-not-token-owner)
        (asserts! (is-standard recipient) err-invalid-recipient)
        (asserts! (not (is-eq sender recipient)) err-invalid-recipient)
        
        (map-set token-owners token-id recipient)
        (map-set owner-token-count sender 
            (- (unwrap-panic (map-get? owner-token-count sender)) u1))
        (map-set owner-token-count recipient 
            (+ (default-to u0 (map-get? owner-token-count recipient)) u1))
        (map-delete listings token-id)
        (ok true)
    )
)

;; Event Management
(define-public (create-event (event-id uint) (name (string-utf8 100)) 
                             (date uint) (venue (string-utf8 100)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> event-id u0) err-invalid-input)
        (asserts! (> (len name) u0) err-invalid-input)
        (asserts! (> (len venue) u0) err-invalid-input)
        (asserts! (is-none (map-get? events event-id)) err-token-exists)
        
        (ok (map-set events event-id {
            name: name,
            date: date,
            venue: venue,
            active: true
        }))
    )
)

(define-public (toggle-event-status (event-id uint))
    (let ((event (unwrap! (map-get? events event-id) err-event-not-found)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set events event-id (merge event {active: (not (get active event))})))
    )
)

;; Minting Functions
(define-public (mint-seat (section (string-ascii 10)) (row uint) (seat-number uint) 
                          (event-id uint) (tier (string-ascii 20)) (recipient principal))
    (let ((token-id (+ (var-get last-token-id) u1)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? token-owners token-id)) err-token-exists)
        (asserts! (is-some (map-get? events event-id)) err-event-not-found)
        (asserts! (is-standard recipient) err-invalid-recipient)
        (asserts! (> (len section) u0) err-invalid-input)
        (asserts! (> row u0) err-invalid-input)
        (asserts! (> seat-number u0) err-invalid-input)
        (asserts! (> (len tier) u0) err-invalid-input)
        
        (map-set token-owners token-id recipient)
        (map-set token-metadata token-id {
            section: section,
            row: row,
            seat-number: seat-number,
            event-id: event-id,
            tier: tier
        })
        (map-set owner-token-count recipient 
            (+ (default-to u0 (map-get? owner-token-count recipient)) u1))
        (var-set last-token-id token-id)
        (ok token-id)
    )
)

(define-public (batch-mint (seats (list 50 {
    section: (string-ascii 10),
    row: uint,
    seat: uint,
    event-id: uint,
    tier: (string-ascii 20),
    recipient: principal
})))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map mint-seat-helper seats))
    )
)

(define-private (mint-seat-helper (seat-data {
    section: (string-ascii 10),
    row: uint,
    seat: uint,
    event-id: uint,
    tier: (string-ascii 20),
    recipient: principal
}))
    (let ((token-id (+ (var-get last-token-id) u1))
          (validated-recipient (get recipient seat-data)))
        (if (is-standard validated-recipient)
            (begin
                (map-set token-owners token-id validated-recipient)
                (map-set token-metadata token-id {
                    section: (get section seat-data),
                    row: (get row seat-data),
                    seat-number: (get seat seat-data),
                    event-id: (get event-id seat-data),
                    tier: (get tier seat-data)
                })
                (map-set owner-token-count validated-recipient
                    (+ (default-to u0 (map-get? owner-token-count validated-recipient)) u1))
                (var-set last-token-id token-id)
                token-id
            )
            u0
        )
    )
)

;; Marketplace Functions
(define-public (list-seat (token-id uint) (price uint))
    (let ((owner (unwrap! (map-get? token-owners token-id) err-token-not-found)))
        (asserts! (is-eq tx-sender owner) err-not-token-owner)
        (asserts! (> price u0) err-invalid-price)
        (ok (map-set listings token-id {
            price: price,
            seller: tx-sender,
            for-sale: true
        }))
    )
)

(define-public (unlist-seat (token-id uint))
    (let ((owner (unwrap! (map-get? token-owners token-id) err-token-not-found)))
        (asserts! (is-eq tx-sender owner) err-not-token-owner)
        (ok (map-delete listings token-id))
    )
)

(define-public (buy-seat (token-id uint))
    (let (
        (listing (unwrap! (map-get? listings token-id) err-listing-not-found))
        (owner (unwrap! (map-get? token-owners token-id) err-token-not-found))
        (price (get price listing))
        (royalty (/ (* price (var-get royalty-percent)) u100))
        (seller-amount (- price royalty))
    )
        (asserts! (get for-sale listing) err-not-for-sale)
        (asserts! (not (is-eq tx-sender owner)) err-not-token-owner)
        (asserts! (is-standard tx-sender) err-invalid-recipient)
        
        (try! (stx-transfer? seller-amount tx-sender (get seller listing)))
        (try! (stx-transfer? royalty tx-sender contract-owner))
        
        (map-set token-owners token-id tx-sender)
        (map-set owner-token-count owner 
            (- (unwrap-panic (map-get? owner-token-count owner)) u1))
        (map-set owner-token-count tx-sender 
            (+ (default-to u0 (map-get? owner-token-count tx-sender)) u1))
        (map-delete listings token-id)
        (ok true)
    )
)

;; Query Functions
(define-read-only (get-seat-metadata (token-id uint))
    (ok (map-get? token-metadata token-id))
)

(define-read-only (get-listing (token-id uint))
    (ok (map-get? listings token-id))
)

(define-read-only (get-event (event-id uint))
    (ok (map-get? events event-id))
)

(define-read-only (get-balance (account principal))
    (ok (default-to u0 (map-get? owner-token-count account)))
)

(define-read-only (is-approved-operator (owner principal) (operator principal))
    (ok (default-to false (map-get? operator-approvals {owner: owner, operator: operator})))
)

;; Operator Management
(define-public (set-approved-operator (operator principal) (approved bool))
    (begin
        (asserts! (is-standard operator) err-invalid-recipient)
        (asserts! (not (is-eq tx-sender operator)) err-invalid-input)
        (ok (map-set operator-approvals {owner: tx-sender, operator: operator} approved))
    )
)

;; Admin Functions
(define-public (set-contract-uri (new-uri (string-utf8 256)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> (len new-uri) u0) err-invalid-input)
        (ok (var-set contract-uri new-uri))
    )
)

(define-public (set-token-uri (token-id uint) (uri (string-utf8 256)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-some (map-get? token-owners token-id)) err-token-not-found)
        (asserts! (> (len uri) u0) err-invalid-input)
        (ok (map-set token-uris token-id uri))
    )
)

(define-public (set-royalty-percent (new-percent uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-percent u100) err-invalid-price)
        (ok (var-set royalty-percent new-percent))
    )
)

(define-read-only (get-contract-uri)
    (ok (var-get contract-uri))
)

(define-read-only (get-royalty-percent)
    (ok (var-get royalty-percent))
)