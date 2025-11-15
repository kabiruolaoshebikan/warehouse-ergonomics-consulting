
(define-constant platform-operator tx-sender)
(define-constant assessment-base-fee u3000)
(define-constant injury-severity-threshold u5)
(define-constant max-consultations u1000)

(define-data-var total-assessments uint u0)
(define-data-var active-cases uint u0)
(define-data-var total-recommendations uint u0)

(define-map consultant-registry principal { certified: bool, specialization: (string-ascii 64), assessments-completed: uint })
(define-map workplace-assessments { case-id: uint } { facility: (string-ascii 128), risk-level: uint, status: (string-ascii 32) })
(define-map injury-data { worker-id: principal, case-id: uint } { injury-type: (string-ascii 64), severity: uint, remediation-needed: bool })
(define-map workstation-designs { design-id: uint } { modifications: (string-ascii 256), implementation-cost: uint, expected-improvement: uint })
(define-map training-records { worker: principal, case: uint } { completed: bool, training-type: (string-ascii 64) })

(define-public (register-consultant (specialization (string-ascii 64)))
  (begin
    (asserts! (is-none (map-get? consultant-registry tx-sender)) (err u1))
    (map-set consultant-registry tx-sender { certified: false, specialization: specialization, assessments-completed: u0 })
    (ok true)))

(define-public (certify-consultant (consultant principal))
  (begin
    (asserts! (is-eq tx-sender platform-operator) (err u2))
    (match (map-get? consultant-registry consultant)
      consultant-data
        (begin
          (map-set consultant-registry consultant (merge consultant-data { certified: true }))
          (ok true))
      (err u3))))

(define-public (create-workplace-assessment (facility (string-ascii 128)) (risk-level uint))
  (let ((case-count (var-get total-assessments)))
    (asserts! (is-some (map-get? consultant-registry tx-sender)) (err u4))
    (asserts! (<= risk-level u10) (err u5))
    (map-set workplace-assessments { case-id: case-count } { facility: facility, risk-level: risk-level, status: "pending" })
    (var-set total-assessments (+ case-count u1))
    (ok case-count)))

(define-public (record-injury (worker principal) (case-id uint) (injury-type (string-ascii 64)) (severity uint))
  (begin
    (asserts! (is-some (map-get? consultant-registry tx-sender)) (err u6))
    (asserts! (<= severity u10) (err u7))
    (map-set injury-data { worker-id: worker, case-id: case-id } { injury-type: injury-type, severity: severity, remediation-needed: (>= severity injury-severity-threshold) })
    (ok true)))

(define-public (propose-workstation-design (design-id uint) (modifications (string-ascii 256)) (cost uint))
  (begin
    (asserts! (is-eq tx-sender platform-operator) (err u8))
    (map-set workstation-designs { design-id: design-id } { modifications: modifications, implementation-cost: cost, expected-improvement: u0 })
    (ok true)))

(define-public (complete-worker-training (worker principal) (case-id uint) (training-type (string-ascii 64)))
  (begin
    (asserts! (is-some (map-get? consultant-registry tx-sender)) (err u9))
    (map-set training-records { worker: worker, case: case-id } { completed: true, training-type: training-type })
    (var-set total-recommendations (+ (var-get total-recommendations) u1))
    (ok true)))

(define-public (close-assessment (case-id uint))
  (begin
    (match (map-get? workplace-assessments { case-id: case-id })
      assessment
        (begin
          (map-set workplace-assessments { case-id: case-id } (merge assessment { status: "completed" }))
          (ok true))
      (err u10))))

(define-read-only (get-consultant-profile (consultant principal))
  (map-get? consultant-registry consultant))

(define-read-only (get-assessment (case-id uint))
  (map-get? workplace-assessments { case-id: case-id }))

(define-read-only (get-injury-record (worker principal) (case-id uint))
  (map-get? injury-data { worker-id: worker, case-id: case-id }))

(define-read-only (get-workstation-design (design-id uint))
  (map-get? workstation-designs { design-id: design-id }))

(define-read-only (get-training-status (worker principal) (case-id uint))
  (map-get? training-records { worker: worker, case: case-id }))

(define-read-only (get-platform-statistics)
  { total-assessments: (var-get total-assessments), active-cases: (var-get active-cases), total-recommendations: (var-get total-recommendations) })

