;; title: it-works-on-staging-famous-last-words
;; version: 1.0.0
;; summary: Archives confident deployments followed by immediate rollbacks
;; description: A smart contract that records deployment attempts, tracks time-to-rollback metrics,
;;              maintains famous last words history, and generates deployment statistics.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-confidence (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-deployment-limit (err u204))
(define-constant err-already-rolled-back (err u205))

;; Maximum confidence level (1-100)
(define-constant max-confidence u100)

;; Data Variables
(define-data-var total-deployments uint u0)
(define-data-var total-rollbacks uint u0)
(define-data-var total-minutes-to-rollback uint u0)
(define-data-var fastest-rollback-id uint u0)
(define-data-var fastest-rollback-time uint u999999)
(define-data-var highest-confidence-fail uint u0)

;; Data Maps
;; Main deployment records
(define-map deployment-records
  { deployment-id: uint }
  {
    deployer: principal,
    famous-last-words: (string-ascii 200),
    confidence-level: uint,
    deployment-timestamp: uint,
    rolled-back: bool,
    rollback-timestamp: uint,
    minutes-to-rollback: uint,
    root-cause: (string-ascii 500),
    environment: (string-ascii 50)
  }
)

;; Track deployments by developer
(define-map developer-records
  { developer: principal }
  {
    total-deployments: uint,
    total-rollbacks: uint,
    success-count: uint,
    average-confidence: uint,
    fastest-rollback: uint
  }
)

;; Famous last words registry (tracks common phrases)
(define-map famous-phrases
  { phrase: (string-ascii 200) }
  {
    times-used: uint,
    rollback-rate: uint,
    last-used-by: principal,
    last-used-timestamp: uint
  }
)

;; Root cause analysis tracking
(define-map root-cause-stats
  { cause-category: (string-ascii 100) }
  {
    occurrence-count: uint,
    average-detection-time: uint,
    last-occurrence: uint
  }
)

;; Public Functions

;; Record a new deployment
(define-public (record-deployment
    (famous-last-words (string-ascii 200))
    (confidence-level uint)
    (environment (string-ascii 50)))
  (let
    (
      (deployment-id (+ (var-get total-deployments) u1))
      (current-time stacks-block-height)
    )
    ;; Validate inputs
    (asserts! (> (len famous-last-words) u0) err-invalid-input)
    (asserts! (and (> confidence-level u0) (<= confidence-level max-confidence)) err-invalid-confidence)
    (asserts! (> (len environment) u0) err-invalid-input)
    
    ;; Store deployment record
    (map-set deployment-records
      { deployment-id: deployment-id }
      {
        deployer: tx-sender,
        famous-last-words: famous-last-words,
        confidence-level: confidence-level,
        deployment-timestamp: current-time,
        rolled-back: false,
        rollback-timestamp: u0,
        minutes-to-rollback: u0,
        root-cause: "",
        environment: environment
      }
    )
    
    ;; Update developer stats
    (update-developer-deployment-stats tx-sender confidence-level)
    
    ;; Track famous phrase
    (update-famous-phrase famous-last-words current-time)
    
    ;; Update global statistics
    (var-set total-deployments deployment-id)
    
    (ok deployment-id)
  )
)

;; Record a rollback for a deployment
(define-public (record-rollback
    (deployment-id uint)
    (root-cause (string-ascii 500))
    (cause-category (string-ascii 100)))
  (let
    (
      (deployment-data (unwrap! (map-get? deployment-records { deployment-id: deployment-id }) err-not-found))
      (current-time stacks-block-height)
      (deployment-time (get deployment-timestamp deployment-data))
      (minutes-elapsed (- current-time deployment-time))
    )
    ;; Validate
    (asserts! (is-eq (get deployer deployment-data) tx-sender) err-owner-only)
    (asserts! (not (get rolled-back deployment-data)) err-already-rolled-back)
    (asserts! (> (len root-cause) u0) err-invalid-input)
    (asserts! (> (len cause-category) u0) err-invalid-input)
    
    ;; Update deployment record
    (map-set deployment-records
      { deployment-id: deployment-id }
      (merge deployment-data {
        rolled-back: true,
        rollback-timestamp: current-time,
        minutes-to-rollback: minutes-elapsed,
        root-cause: root-cause
      })
    )
    
    ;; Update developer rollback stats
    (update-developer-rollback-stats tx-sender minutes-elapsed)
    
    ;; Update root cause statistics
    (update-root-cause-stats cause-category minutes-elapsed current-time)
    
    ;; Update global statistics
    (var-set total-rollbacks (+ (var-get total-rollbacks) u1))
    (var-set total-minutes-to-rollback (+ (var-get total-minutes-to-rollback) minutes-elapsed))
    
    ;; Check if this is the fastest rollback
    (if (< minutes-elapsed (var-get fastest-rollback-time))
      (begin
        (var-set fastest-rollback-id deployment-id)
        (var-set fastest-rollback-time minutes-elapsed)
      )
      true
    )
    
    ;; Track highest confidence that failed
    (if (> (get confidence-level deployment-data) (var-get highest-confidence-fail))
      (var-set highest-confidence-fail (get confidence-level deployment-data))
      true
    )
    
    (ok true)
  )
)

;; Private Functions

;; Update developer deployment statistics
(define-private (update-developer-deployment-stats (developer principal) (confidence uint))
  (let
    (
      (current-stats (default-to
        { total-deployments: u0, total-rollbacks: u0, success-count: u0, average-confidence: u0, fastest-rollback: u999999 }
        (map-get? developer-records { developer: developer })
      ))
      (total-deps (get total-deployments current-stats))
      (current-avg (get average-confidence current-stats))
      (new-avg (/ (+ (* current-avg total-deps) confidence) (+ total-deps u1)))
    )
    (map-set developer-records
      { developer: developer }
      (merge current-stats {
        total-deployments: (+ total-deps u1),
        average-confidence: new-avg
      })
    )
  )
)

;; Update developer rollback statistics
(define-private (update-developer-rollback-stats (developer principal) (rollback-time uint))
  (let
    (
      (current-stats (unwrap-panic (map-get? developer-records { developer: developer })))
      (current-fastest (get fastest-rollback current-stats))
    )
    (map-set developer-records
      { developer: developer }
      (merge current-stats {
        total-rollbacks: (+ (get total-rollbacks current-stats) u1),
        fastest-rollback: (if (< rollback-time current-fastest) rollback-time current-fastest)
      })
    )
  )
)

;; Update famous phrase tracking
(define-private (update-famous-phrase (phrase (string-ascii 200)) (timestamp uint))
  (let
    (
      (current-data (default-to
        { times-used: u0, rollback-rate: u0, last-used-by: tx-sender, last-used-timestamp: u0 }
        (map-get? famous-phrases { phrase: phrase })
      ))
    )
    (map-set famous-phrases
      { phrase: phrase }
      (merge current-data {
        times-used: (+ (get times-used current-data) u1),
        last-used-by: tx-sender,
        last-used-timestamp: timestamp
      })
    )
  )
)

;; Update root cause statistics
(define-private (update-root-cause-stats (cause (string-ascii 100)) (detection-time uint) (timestamp uint))
  (let
    (
      (current-data (default-to
        { occurrence-count: u0, average-detection-time: u0, last-occurrence: u0 }
        (map-get? root-cause-stats { cause-category: cause })
      ))
      (occurrences (get occurrence-count current-data))
      (current-avg (get average-detection-time current-data))
      (new-avg (/ (+ (* current-avg occurrences) detection-time) (+ occurrences u1)))
    )
    (map-set root-cause-stats
      { cause-category: cause }
      {
        occurrence-count: (+ occurrences u1),
        average-detection-time: new-avg,
        last-occurrence: timestamp
      }
    )
  )
)

;; Read-Only Functions

;; Get deployment details
(define-read-only (get-deployment (deployment-id uint))
  (ok (map-get? deployment-records { deployment-id: deployment-id }))
)

;; Get developer statistics
(define-read-only (get-developer-stats (developer principal))
  (ok (map-get? developer-records { developer: developer }))
)

;; Get famous phrase statistics
(define-read-only (get-phrase-stats (phrase (string-ascii 200)))
  (ok (map-get? famous-phrases { phrase: phrase }))
)

;; Get root cause statistics
(define-read-only (get-root-cause-stats (cause (string-ascii 100)))
  (ok (map-get? root-cause-stats { cause-category: cause }))
)

;; Get total deployments
(define-read-only (get-total-deployments)
  (ok (var-get total-deployments))
)

;; Get total rollbacks
(define-read-only (get-total-rollbacks)
  (ok (var-get total-rollbacks))
)

;; Calculate deployment success rate
(define-read-only (get-success-rate)
  (let
    (
      (total-deps (var-get total-deployments))
      (total-rolls (var-get total-rollbacks))
    )
    (if (> total-deps u0)
      (ok (/ (* (- total-deps total-rolls) u100) total-deps))
      (ok u0)
    )
  )
)

;; Get average rollback time
(define-read-only (get-average-rollback-time)
  (let
    (
      (total-rolls (var-get total-rollbacks))
      (total-time (var-get total-minutes-to-rollback))
    )
    (if (> total-rolls u0)
      (ok (/ total-time total-rolls))
      (ok u0)
    )
  )
)

;; Get fastest rollback info
(define-read-only (get-fastest-rollback-info)
  (ok {
    deployment-id: (var-get fastest-rollback-id),
    minutes: (var-get fastest-rollback-time)
  })
)

;; Get contract summary
(define-read-only (get-contract-summary)
  (ok {
    total-deployments: (var-get total-deployments),
    total-rollbacks: (var-get total-rollbacks),
    total-minutes-to-rollback: (var-get total-minutes-to-rollback),
    fastest-rollback-time: (var-get fastest-rollback-time),
    highest-confidence-fail: (var-get highest-confidence-fail)
  })
)
