;; title: smart-contracts-currency
;; version: 1.0.0
;; summary: A professional fungible token implementation following SIP-010 standard
;; description: This contract implements a fungible token with minting, burning,
;;              transfer capabilities, and comprehensive access controls.

;; traits
(impl-trait 'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE.sip-010-trait-ft-standard.sip-010-trait)

;; token definitions
(define-fungible-token currency)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-token-already-initialized (err u104))

;; data vars
(define-data-var token-name (string-ascii 32) "Currency Token")
(define-data-var token-symbol (string-ascii 10) "CURR")
(define-data-var token-decimals uint u6)
(define-data-var token-uri (optional (string-utf8 256)) none)
(define-data-var is-initialized bool false)

;; data maps
(define-map authorized-minters principal bool)

;; public functions

;; Initialize token metadata (can only be called once)
(define-public (initialize (name (string-ascii 32)) 
                          (symbol (string-ascii 10)) 
                          (decimals uint) 
                          (uri (optional (string-utf8 256))))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (var-get is-initialized)) err-token-already-initialized)
    (var-set token-name name)
    (var-set token-symbol symbol)
    (var-set token-decimals decimals)
    (var-set token-uri uri)
    (var-set is-initialized true)
    (ok true)))

;; SIP-010 Transfer function
(define-public (transfer (amount uint) 
                        (sender principal) 
                        (recipient principal) 
                        (memo (optional (buff 34))))
  (begin
    (asserts! (is-eq tx-sender sender) err-not-authorized)
    (asserts! (> amount u0) err-invalid-amount)
    (try! (ft-transfer? currency amount sender recipient))
    (match memo to-print (print to-print) 0x)
    (ok true)))

;; Mint new tokens (only authorized minters)
(define-public (mint (amount uint) (recipient principal))
  (begin
    (asserts! (or (is-eq tx-sender contract-owner) 
                  (is-authorized-minter tx-sender)) 
              err-not-authorized)
    (asserts! (> amount u0) err-invalid-amount)
    (ft-mint? currency amount recipient)))

;; Burn tokens from sender's balance
(define-public (burn (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (ft-burn? currency amount tx-sender)))

;; Add authorized minter (owner only)
(define-public (add-minter (minter principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-minters minter true))))

;; Remove authorized minter (owner only)
(define-public (remove-minter (minter principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-delete authorized-minters minter))))

;; Update token URI (owner only)
(define-public (set-token-uri (uri (optional (string-utf8 256))))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set token-uri uri))))

;; read only functions

;; SIP-010 Get token name
(define-read-only (get-name)
  (ok (var-get token-name)))

;; SIP-010 Get token symbol
(define-read-only (get-symbol)
  (ok (var-get token-symbol)))

;; SIP-010 Get token decimals
(define-read-only (get-decimals)
  (ok (var-get token-decimals)))

;; SIP-010 Get balance of account
(define-read-only (get-balance (account principal))
  (ok (ft-get-balance currency account)))

;; SIP-010 Get total supply
(define-read-only (get-total-supply)
  (ok (ft-get-supply currency)))

;; SIP-010 Get token URI
(define-read-only (get-token-uri)
  (ok (var-get token-uri)))

;; Check if principal is authorized minter
(define-read-only (is-authorized-minter (minter principal))
  (default-to false (map-get? authorized-minters minter)))

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner))

;; private functions

;; Helper function to validate transfer amounts
(define-private (is-valid-amount (amount uint))
  (> amount u0))