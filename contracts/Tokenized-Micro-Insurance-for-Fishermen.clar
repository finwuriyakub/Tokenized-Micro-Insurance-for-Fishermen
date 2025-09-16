(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-insufficient-funds (err u102))
(define-constant err-policy-expired (err u103))
(define-constant err-storm-not-reported (err u104))
(define-constant err-already-claimed (err u105))
(define-constant err-invalid-premium (err u106))
(define-constant err-invalid-coverage (err u107))

(define-data-var next-policy-id uint u1)
(define-data-var total-pool uint u0)
(define-data-var storm-threshold uint u80)

(define-map policies
  { policy-id: uint }
  {
    fisherman: principal,
    premium: uint,
    coverage: uint,
    start-block: uint,
    duration-blocks: uint,
    active: bool,
    claimed: bool
  })

(define-map storms
  { storm-id: uint }
  {
    reporter: principal,
    intensity: uint,
    block-height: uint,
    verified: bool
  })

(define-map fisherman-policies
  { fisherman: principal }
  { policy-ids: (list 50 uint) })

(define-data-var next-storm-id uint u1)

(define-public (create-policy (premium uint) (coverage uint) (duration-blocks uint))
  (let ((policy-id (var-get next-policy-id))
        (current-block stacks-block-height))
    (asserts! (> premium u0) err-invalid-premium)
    (asserts! (> coverage u0) err-invalid-coverage)
    (asserts! (> duration-blocks u0) err-invalid-coverage)
    (try! (stx-transfer? premium tx-sender (as-contract tx-sender)))
    (begin
      (map-set policies
        { policy-id: policy-id }
        {
          fisherman: tx-sender,
          premium: premium,
          coverage: coverage,
          start-block: current-block,
          duration-blocks: duration-blocks,
          active: true,
          claimed: false
        })
      (var-set total-pool (+ (var-get total-pool) premium))
      (var-set next-policy-id (+ policy-id u1))
      (try! (update-fisherman-policies tx-sender policy-id))
      (ok policy-id))))

(define-private (update-fisherman-policies (fisherman principal) (policy-id uint))
  (let ((current-policies (default-to (list) (get policy-ids (map-get? fisherman-policies { fisherman: fisherman })))))
    (map-set fisherman-policies
      { fisherman: fisherman }
      { policy-ids: (unwrap! (as-max-len? (append current-policies policy-id) u50) (err u999)) })
    (ok true)))

(define-public (report-storm (intensity uint))
  (let ((storm-id (var-get next-storm-id))
        (current-block stacks-block-height))
    (asserts! (>= intensity (var-get storm-threshold)) err-storm-not-reported)
    (map-set storms
      { storm-id: storm-id }
      {
        reporter: tx-sender,
        intensity: intensity,
        block-height: current-block,
        verified: false
      })
    (var-set next-storm-id (+ storm-id u1))
    (ok storm-id)))

(define-public (verify-storm (storm-id uint))
  (let ((storm-data (unwrap! (map-get? storms { storm-id: storm-id }) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set storms
      { storm-id: storm-id }
      (merge storm-data { verified: true }))
    (ok true)))

(define-public (claim-payout (policy-id uint) (storm-id uint))
  (let ((policy-data (unwrap! (map-get? policies { policy-id: policy-id }) err-not-found))
        (storm-data (unwrap! (map-get? storms { storm-id: storm-id }) err-not-found))
        (current-block stacks-block-height))
    (asserts! (is-eq (get fisherman policy-data) tx-sender) err-owner-only)
    (asserts! (get active policy-data) err-policy-expired)
    (asserts! (not (get claimed policy-data)) err-already-claimed)
    (asserts! (get verified storm-data) err-storm-not-reported)
    (asserts! (<= (get start-block policy-data) (get block-height storm-data)) err-storm-not-reported)
    (asserts! (<= (get block-height storm-data) (+ (get start-block policy-data) (get duration-blocks policy-data))) err-policy-expired)
    (asserts! (>= (stx-get-balance (as-contract tx-sender)) (get coverage policy-data)) err-insufficient-funds)
    (try! (as-contract (stx-transfer? (get coverage policy-data) tx-sender (get fisherman policy-data))))
    (map-set policies
      { policy-id: policy-id }
      (merge policy-data { claimed: true }))
    (var-set total-pool (- (var-get total-pool) (get coverage policy-data)))
    (ok (get coverage policy-data))))

(define-public (deactivate-policy (policy-id uint))
  (let ((policy-data (unwrap! (map-get? policies { policy-id: policy-id }) err-not-found)))
    (asserts! (is-eq tx-sender (get fisherman policy-data)) err-owner-only)
    (asserts! (get active policy-data) err-policy-expired)
    (map-set policies
      { policy-id: policy-id }
      (merge policy-data { active: false }))
    (ok true)))

(define-public (update-storm-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set storm-threshold new-threshold)
    (ok true)))

(define-public (emergency-withdraw (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (>= (stx-get-balance (as-contract tx-sender)) amount) err-insufficient-funds)
    (as-contract (stx-transfer? amount tx-sender contract-owner))))

(define-read-only (get-policy (policy-id uint))
  (map-get? policies { policy-id: policy-id }))

(define-read-only (get-storm (storm-id uint))
  (map-get? storms { storm-id: storm-id }))

(define-read-only (get-fisherman-policies (fisherman principal))
  (map-get? fisherman-policies { fisherman: fisherman }))

(define-read-only (get-pool-balance)
  (stx-get-balance (as-contract tx-sender)))

(define-read-only (get-total-pool)
  (var-get total-pool))

(define-read-only (get-storm-threshold)
  (var-get storm-threshold))

(define-read-only (get-next-policy-id)
  (var-get next-policy-id))

(define-read-only (get-next-storm-id)
  (var-get next-storm-id))

(define-read-only (is-policy-active (policy-id uint))
  (match (map-get? policies { policy-id: policy-id })
    policy-data
      (let ((current-block stacks-block-height))
        (and (get active policy-data)
             (<= (get start-block policy-data) current-block)
             (<= current-block (+ (get start-block policy-data) (get duration-blocks policy-data)))))
    false))

(define-read-only (get-contract-info)
  {
    owner: contract-owner,
    next-policy-id: (var-get next-policy-id),
    next-storm-id: (var-get next-storm-id),
    total-pool: (var-get total-pool),
    pool-balance: (stx-get-balance (as-contract tx-sender)),
    storm-threshold: (var-get storm-threshold)
  })
