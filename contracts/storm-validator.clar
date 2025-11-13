(define-constant err-unauthorized (err u300))
(define-constant err-already-voted (err u301))
(define-constant err-invalid-score (err u302))
(define-constant err-insufficient-credibility (err u303))

(define-constant min-credibility-to-report u10)
(define-constant votes-required-approval  u3)
(define-constant credibility-reward u5)
(define-constant credibility-penalty  u10)

(define-map validators
  { validator: principal }
  {
    credibility-score: uint,
    total-reports: uint,
    accurate-reports: uint,
    last-report-block: uint
  })

(define-map storm-validations
  { storm-id: uint }
  {
    reporter: principal,
    approve-votes: uint,
    reject-votes: uint,
    voters: (list 20 principal),
    finalized: bool,
    approved: bool
  })

(define-data-var next-validation-id uint u1)

(define-public (register-validator)
  (let ((existing (map-get? validators { validator: tx-sender })))
    (if (is-none existing)
      (begin
        (map-set validators
          { validator: tx-sender }
          {
            credibility-score: u50,
            total-reports: u0,
            accurate-reports: u0,
            last-report-block: stacks-block-height
          })
        (ok true))
      (ok false))))

(define-public (submit-storm-validation (storm-id uint) (reporter principal))
  (let ((validator-data (unwrap! (map-get? validators { validator: reporter }) err-unauthorized)))
    (asserts! (>= (get credibility-score validator-data) min-credibility-to-report) err-insufficient-credibility)
    (map-set storm-validations
      { storm-id: storm-id }
      {
        reporter: reporter,
        approve-votes: u0,
        reject-votes: u0,
        voters: (list),
        finalized: false,
        approved: false
      })
    (ok storm-id)))

(define-public (vote-on-storm (storm-id uint) (approve bool))
  (let ((validation (unwrap! (map-get? storm-validations { storm-id: storm-id }) err-unauthorized))
        (voter-data (unwrap! (map-get? validators { validator: tx-sender }) err-unauthorized))
        (current-voters (get voters validation)))
    (asserts! (not (get finalized validation)) err-unauthorized)
    (asserts! (is-none (index-of current-voters tx-sender)) err-already-voted)
    (let ((new-voters (unwrap! (as-max-len? (append current-voters tx-sender) u20) err-unauthorized))
          (new-approve (if approve (+ (get approve-votes validation) u1) (get approve-votes validation)))
          (new-reject (if (not approve) (+ (get reject-votes validation) u1) (get reject-votes validation))))
      (map-set storm-validations
        { storm-id: storm-id }
        (merge validation {
          approve-votes: new-approve,
          reject-votes: new-reject,
          voters: new-voters
        }))
      (ok true))))

(define-public (finalize-validation (storm-id uint))
  (let ((validation (unwrap! (map-get? storm-validations { storm-id: storm-id }) err-unauthorized))
        (reporter-data (unwrap! (map-get? validators { validator: (get reporter validation) }) err-unauthorized)))
    (asserts! (not (get finalized validation)) err-unauthorized)
    (asserts! (>= (+ (get approve-votes validation) (get reject-votes validation)) votes-required-approval) err-unauthorized)
    (let ((is-approved (> (get approve-votes validation) (get reject-votes validation)))
          (new-credibility (if is-approved 
                             (+ (get credibility-score reporter-data) credibility-reward)
                             (- (get credibility-score reporter-data) credibility-penalty)))
          (new-accurate (if is-approved (+ (get accurate-reports reporter-data) u1) (get accurate-reports reporter-data))))
      (map-set storm-validations
        { storm-id: storm-id }
        (merge validation { finalized: true, approved: is-approved }))
      (map-set validators
        { validator: (get reporter validation) }
        (merge reporter-data {
          credibility-score: new-credibility,
          total-reports: (+ (get total-reports reporter-data) u1),
          accurate-reports: new-accurate
        }))
      (ok is-approved))))

(define-read-only (get-validator-info (validator principal))
  (map-get? validators { validator: validator }))

(define-read-only (get-validation-status (storm-id uint))
  (map-get? storm-validations { storm-id: storm-id }))

(define-read-only (calculate-reputation (validator principal))
  (match (map-get? validators { validator: validator })
    data
      (if (> (get total-reports data) u0)
        (ok (/ (* (get accurate-reports data) u100) (get total-reports data)))
        (ok u0))
    err-unauthorized))
