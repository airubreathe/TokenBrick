;; title: TokenBrick
;; version: 1.0.0
;; summary: A platform for fractional ownership of real-world assets through NFTs
;; description: This contract enables tokenization of real-world assets (like real estate)
;;              by issuing NFTs representing equity shares with dividend distribution rights.

;; traits
(define-trait nft-trait
    (
        (get-last-token-id () (response uint uint))
        (get-token-uri (uint) (response (optional (string-ascii 256)) uint))
        (get-owner (uint) (response (optional principal) uint))
        (transfer (uint principal principal) (response bool uint))
    )
)

;; token definitions
(define-non-fungible-token asset-share uint)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-asset-not-found (err u102))
(define-constant err-asset-already-exists (err u103))
(define-constant err-invalid-share (err u104))
(define-constant err-insufficient-dividends (err u105))
(define-constant err-already-claimed (err u106))
(define-constant err-asset-not-active (err u107))
(define-constant err-invalid-price (err u108))
(define-constant err-transfer-failed (err u109))

;; data vars
(define-data-var last-token-id uint u0)
(define-data-var last-asset-id uint u0)

;; data maps

;; Asset registry: stores information about each real-world asset
(define-map assets
    uint  ;; asset-id
    {
        name: (string-ascii 50),
        description: (string-ascii 500),
        total-shares: uint,
        shares-issued: uint,
        value-per-share: uint,  ;; in micro-STX
        owner: principal,
        active: bool,
        created-at: uint
    }
)

;; Maps token-id to asset-id
(define-map token-to-asset uint uint)

;; Tracks token ownership details
(define-map token-details
    uint  ;; token-id
    {
        asset-id: uint,
        share-number: uint,
        minted-at: uint
    }
)

;; Dividend tracking per asset
(define-map asset-dividends
    uint  ;; asset-id
    {
        total-dividends: uint,
        dividends-per-share: uint,
        last-distribution: uint
    }
)

;; Tracks dividend claims per token
(define-map dividend-claims
    {token-id: uint, distribution-id: uint}
    bool
)

;; Distribution counter per asset
(define-map distribution-counter uint uint)

;; public functions

;; Create a new asset
(define-public (create-asset
    (name (string-ascii 50))
    (description (string-ascii 500))
    (total-shares uint)
    (value-per-share uint))
    (let
        (
            (asset-id (+ (var-get last-asset-id) u1))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> total-shares u0) err-invalid-share)
        (asserts! (> value-per-share u0) err-invalid-price)

        (map-set assets asset-id {
            name: name,
            description: description,
            total-shares: total-shares,
            shares-issued: u0,
            value-per-share: value-per-share,
            owner: tx-sender,
            active: true,
            created-at: stacks-block-height
        })

        (map-set asset-dividends asset-id {
            total-dividends: u0,
            dividends-per-share: u0,
            last-distribution: u0
        })

        (map-set distribution-counter asset-id u0)

        (var-set last-asset-id asset-id)
        (ok asset-id)
    )
)

;; Mint a new share NFT for an asset
(define-public (mint-share (asset-id uint) (recipient principal))
    (let
        (
            (asset (unwrap! (map-get? assets asset-id) err-asset-not-found))
            (token-id (+ (var-get last-token-id) u1))
            (new-shares-issued (+ (get shares-issued asset) u1))
        )
        (asserts! (is-eq tx-sender (get owner asset)) err-owner-only)
        (asserts! (get active asset) err-asset-not-active)
        (asserts! (<= new-shares-issued (get total-shares asset)) err-invalid-share)

        (try! (nft-mint? asset-share token-id recipient))

        (map-set token-to-asset token-id asset-id)
        (map-set token-details token-id {
            asset-id: asset-id,
            share-number: new-shares-issued,
            minted-at: stacks-block-height
        })

        (map-set assets asset-id (merge asset {shares-issued: new-shares-issued}))

        (var-set last-token-id token-id)
        (ok token-id)
    )
)

;; Transfer a share NFT
(define-public (transfer (token-id uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) err-not-token-owner)
        (nft-transfer? asset-share token-id sender recipient)
    )
)

;; Distribute dividends to an asset
(define-public (distribute-dividends (asset-id uint) (amount uint))
    (let
        (
            (asset (unwrap! (map-get? assets asset-id) err-asset-not-found))
            (dividend-info (unwrap! (map-get? asset-dividends asset-id) err-asset-not-found))
            (shares-issued (get shares-issued asset))
            (distribution-id (+ (unwrap! (map-get? distribution-counter asset-id) err-asset-not-found) u1))
        )
        (asserts! (is-eq tx-sender (get owner asset)) err-owner-only)
        (asserts! (> shares-issued u0) err-invalid-share)
        (asserts! (> amount u0) err-invalid-price)

        (let
            (
                (dividends-per-share (/ amount shares-issued))
            )
            (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

            (map-set asset-dividends asset-id {
                total-dividends: (+ (get total-dividends dividend-info) amount),
                dividends-per-share: dividends-per-share,
                last-distribution: stacks-block-height
            })

            (map-set distribution-counter asset-id distribution-id)

            (ok {distribution-id: distribution-id, dividends-per-share: dividends-per-share})
        )
    )
)

;; Claim dividends for a specific token
(define-public (claim-dividends (token-id uint))
    (let
        (
            (token-owner (unwrap! (nft-get-owner? asset-share token-id) err-not-token-owner))
            (token-info (unwrap! (map-get? token-details token-id) err-not-token-owner))
            (asset-id (get asset-id token-info))
            (dividend-info (unwrap! (map-get? asset-dividends asset-id) err-asset-not-found))
            (distribution-id (unwrap! (map-get? distribution-counter asset-id) err-asset-not-found))
            (claim-key {token-id: token-id, distribution-id: distribution-id})
        )
        (asserts! (is-eq tx-sender token-owner) err-not-token-owner)
        (asserts! (is-none (map-get? dividend-claims claim-key)) err-already-claimed)
        (asserts! (> (get dividends-per-share dividend-info) u0) err-insufficient-dividends)

        (let
            (
                (payout (get dividends-per-share dividend-info))
            )
            (map-set dividend-claims claim-key true)

            (as-contract (stx-transfer? payout tx-sender token-owner))
        )
    )
)

;; Toggle asset active status
(define-public (toggle-asset-status (asset-id uint))
    (let
        (
            (asset (unwrap! (map-get? assets asset-id) err-asset-not-found))
        )
        (asserts! (is-eq tx-sender (get owner asset)) err-owner-only)

        (ok (map-set assets asset-id (merge asset {active: (not (get active asset))})))
    )
)

;; read only functions

;; Get asset information
(define-read-only (get-asset (asset-id uint))
    (ok (unwrap! (map-get? assets asset-id) err-asset-not-found))
)

;; Get token details
(define-read-only (get-token-info (token-id uint))
    (ok (unwrap! (map-get? token-details token-id) err-not-token-owner))
)

;; Get asset dividend information
(define-read-only (get-dividend-info (asset-id uint))
    (ok (unwrap! (map-get? asset-dividends asset-id) err-asset-not-found))
)

;; Check if dividends have been claimed
(define-read-only (has-claimed-dividends (token-id uint) (distribution-id uint))
    (ok (default-to false (map-get? dividend-claims {token-id: token-id, distribution-id: distribution-id})))
)

;; Get current distribution ID for an asset
(define-read-only (get-distribution-id (asset-id uint))
    (ok (default-to u0 (map-get? distribution-counter asset-id)))
)

;; Get last token ID
(define-read-only (get-last-token-id)
    (ok (var-get last-token-id))
)

;; Get last asset ID
(define-read-only (get-last-asset-id)
    (ok (var-get last-asset-id))
)

;; Get token owner
(define-read-only (get-owner (token-id uint))
    (ok (nft-get-owner? asset-share token-id))
)

;; Get token URI (placeholder for metadata)
(define-read-only (get-token-uri (token-id uint))
    (ok none)
)

;; private functions
;; (none currently needed)
