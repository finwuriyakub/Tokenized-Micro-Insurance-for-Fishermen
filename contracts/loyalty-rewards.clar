(define-constant err-invalid-tier (err u200))
(define-constant err-invalid-points (err u201))

(define-constant tier-bronze u100)
(define-constant tier-silver u250)
(define-constant tier-gold u500)
(define-constant tier-platinum u1000)

(define-constant discount-bronze u5)
(define-constant discount-silver u10)
(define-constant discount-gold u15)
(define-constant discount-platinum u20)

(define-map loyalty-accounts
  { fisherman: principal }
  {
    total-points: uint,
    total-policies: uint,
    current-tier: (string-ascii 10),
    lifetime-premiums: uint
  })

(define-map tier-milestones
  { tier-name: (string-ascii 10) }
  {
    points-required: uint,
    discount-percent: uint
  })

(define-private (initialize-tiers)
  (begin
    (map-set tier-milestones { tier-name: "Bronze" } { points-required: tier-bronze, discount-percent: discount-bronze })
    (map-set tier-milestones { tier-name: "Silver" } { points-required: tier-silver, discount-percent: discount-silver })
    (map-set tier-milestones { tier-name: "Gold" } { points-required: tier-gold, discount-percent: discount-gold })
    (map-set tier-milestones { tier-name: "Platinum" } { points-required: tier-platinum, discount-percent: discount-platinum })
    true))

(initialize-tiers)

(define-private (calculate-tier (points uint))
  (if (>= points tier-platinum)
    "Platinum"
    (if (>= points tier-gold)
      "Gold"
      (if (>= points tier-silver)
        "Silver"
        (if (>= points tier-bronze)
          "Bronze"
          "None")))))

(define-public (record-policy-purchase (fisherman principal) (premium uint))
  (let ((current-account (default-to 
          { total-points: u0, total-policies: u0, current-tier: "None", lifetime-premiums: u0 }
          (map-get? loyalty-accounts { fisherman: fisherman })))
        (points-earned (/ premium u100000))
        (new-points (+ (get total-points current-account) points-earned))
        (new-tier (calculate-tier new-points)))
    (map-set loyalty-accounts
      { fisherman: fisherman }
      {
        total-points: new-points,
        total-policies: (+ (get total-policies current-account) u1),
        current-tier: new-tier,
        lifetime-premiums: (+ (get lifetime-premiums current-account) premium)
      })
    (ok new-points)))

(define-read-only (get-loyalty-account (fisherman principal))
  (map-get? loyalty-accounts { fisherman: fisherman }))

(define-read-only (calculate-discounted-premium (fisherman principal) (base-premium uint))
  (let ((account (map-get? loyalty-accounts { fisherman: fisherman })))
    (match account
      account-data
        (let ((tier-info (unwrap! (map-get? tier-milestones { tier-name: (get current-tier account-data) }) (ok base-premium)))
              (discount (get discount-percent tier-info))
              (discount-amount (/ (* base-premium discount) u100)))
          (ok (- base-premium discount-amount)))
      (ok base-premium))))

(define-read-only (get-tier-info (tier-name (string-ascii 10)))
  (map-get? tier-milestones { tier-name: tier-name }))
  