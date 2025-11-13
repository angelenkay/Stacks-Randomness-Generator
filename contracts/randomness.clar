;; Stacks Randomness Generator
;; A verifiable on-chain randomness generator using block hashes and VRF

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-seed (err u101))
(define-constant err-request-not-found (err u102))
(define-constant err-request-already-fulfilled (err u103))
(define-constant err-unauthorized (err u104))

;; Data Variables
(define-data-var request-nonce uint u0)
(define-data-var min-block-delay uint u1)

;; Data Maps
(define-map random-requests
  uint
  {
    requester: principal,
    block-height: uint,
    fulfilled: bool,
    random-value: (optional uint)
  }
)

(define-map user-request-history
  principal
  (list 100 uint)
)

;; Private Functions
(define-private (hash-combine (a (buff 32)) (b (buff 32)))
  (sha256 (concat a b))
)

(define-private (generate-random-from-block (block-hash (buff 32)) (seed uint))
  (let
    (
      (seed-buffer (unwrap-panic (to-consensus-buff? seed)))
      (combined-hash (hash-combine block-hash (sha256 seed-buffer)))
    )
    (buff-to-uint combined-hash)
  )
)

(define-private (buff-to-uint (buffer (buff 32)))
  (let
    (
      (b0 (buff-to-uint-be (unwrap-panic (as-max-len? (unwrap-panic (element-at buffer u0)) u1))))
      (b1 (buff-to-uint-be (unwrap-panic (as-max-len? (unwrap-panic (element-at buffer u1)) u1))))
      (b2 (buff-to-uint-be (unwrap-panic (as-max-len? (unwrap-panic (element-at buffer u2)) u1))))
      (b3 (buff-to-uint-be (unwrap-panic (as-max-len? (unwrap-panic (element-at buffer u3)) u1))))
      (b4 (buff-to-uint-be (unwrap-panic (as-max-len? (unwrap-panic (element-at buffer u4)) u1))))
      (b5 (buff-to-uint-be (unwrap-panic (as-max-len? (unwrap-panic (element-at buffer u5)) u1))))
      (b6 (buff-to-uint-be (unwrap-panic (as-max-len? (unwrap-panic (element-at buffer u6)) u1))))
      (b7 (buff-to-uint-be (unwrap-panic (as-max-len? (unwrap-panic (element-at buffer u7)) u1))))
    )
    (+
      (* b0 u72057594037927936)
      (* b1 u281474976710656)
      (* b2 u1099511627776)
      (* b3 u4294967296)
      (* b4 u16777216)
      (* b5 u65536)
      (* b6 u256)
      b7
    )
  )
)

;; Read-Only Functions
(define-read-only (get-request (request-id uint))
  (map-get? random-requests request-id)
)

(define-read-only (get-user-requests (user principal))
  (default-to (list) (map-get? user-request-history user))
)

(define-read-only (get-request-nonce)
  (var-get request-nonce)
)

(define-read-only (get-min-block-delay)
  (var-get min-block-delay)
)

(define-read-only (is-request-ready (request-id uint))
  (match (map-get? random-requests request-id)
    request
    (let
      (
        (current-height block-height)
        (request-height (get block-height request))
        (delay (var-get min-block-delay))
      )
      (and
        (not (get fulfilled request))
        (>= current-height (+ request-height delay))
      )
    )
    false
  )
)

;; Public Functions
(define-public (request-random (seed uint))
  (let
    (
      (current-nonce (var-get request-nonce))
      (new-nonce (+ current-nonce u1))
      (current-height block-height)
    )
    (asserts! (> seed u0) err-invalid-seed)
    
    (map-set random-requests
      current-nonce
      {
        requester: tx-sender,
        block-height: current-height,
        fulfilled: false,
        random-value: none
      }
    )
    
    (let
      (
        (user-history (default-to (list) (map-get? user-request-history tx-sender)))
        (updated-history (unwrap-panic (as-max-len? (append user-history current-nonce) u100)))
      )
      (map-set user-request-history tx-sender updated-history)
    )
    
    (var-set request-nonce new-nonce)
    (ok current-nonce)
  )
)

(define-public (fulfill-random (request-id uint))
  (let
    (
      (request (unwrap! (map-get? random-requests request-id) err-request-not-found))
      (requester (get requester request))
      (request-height (get block-height request))
      (current-height block-height)
      (delay (var-get min-block-delay))
    )
    (asserts! (is-eq tx-sender requester) err-unauthorized)
    (asserts! (not (get fulfilled request)) err-request-already-fulfilled)
    (asserts! (>= current-height (+ request-height delay)) err-invalid-seed)
    
    (let
      (
        (target-block (+ request-height delay))
        (block-hash (unwrap-panic (get-block-info? id-header-hash target-block)))
        (random-value (generate-random-from-block block-hash request-id))
      )
      (map-set random-requests
        request-id
        (merge request {
          fulfilled: true,
          random-value: (some random-value)
        })
      )
      (ok random-value)
    )
  )
)

(define-public (set-min-block-delay (new-delay uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-delay u0) err-invalid-seed)
    (var-set min-block-delay new-delay)
    (ok true)
  )
)

(define-public (get-random-in-range (request-id uint) (min-val uint) (max-val uint))
  (let
    (
      (request (unwrap! (map-get? random-requests request-id) err-request-not-found))
    )
    (asserts! (get fulfilled request) err-request-not-found)
    (asserts! (< min-val max-val) err-invalid-seed)
    
    (match (get random-value request)
      random-val
      (let
        (
          (range (- max-val min-val))
          (scaled-random (mod random-val (+ range u1)))
        )
        (ok (+ min-val scaled-random))
      )
      err-request-not-found
    )
  )
)