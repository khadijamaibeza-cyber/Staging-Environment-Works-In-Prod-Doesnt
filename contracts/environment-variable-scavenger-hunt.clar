;; title: environment-variable-scavenger-hunt
;; version: 1.0.0
;; summary: Tracks hours spent discovering missing environment variables in production
;; description: A smart contract that records debugging sessions, tracks missing environment
;;              variables, maintains leaderboards, and calculates total time lost to env var issues.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-hours (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-session-limit (err u105))

;; Data Variables
(define-data-var total-sessions uint u0)
(define-data-var total-hours-lost uint u0)
(define-data-var total-env-vars-found uint u0)
(define-data-var longest-session-id uint u0)
(define-data-var longest-session-hours uint u0)

;; Data Maps
;; Main session tracking map
(define-map debugging-sessions
  { session-id: uint }
  {
    developer: principal,
    hours-spent: uint,
    env-var-name: (string-ascii 100),
    resolution: (string-ascii 500),
    timestamp: uint,
    severity: uint
  }
)

;; Track sessions by developer
(define-map developer-sessions
  { developer: principal }
  {
    session-count: uint,
    total-hours: uint,
    vars-found: uint
  }
)

;; Track specific environment variables
(define-map env-var-registry
  { var-name: (string-ascii 100) }
  {
    times-missing: uint,
    last-found-by: principal,
    last-found-timestamp: uint,
    average-hours-to-find: uint
  }
)

;; Leaderboard for longest sessions
(define-map session-leaderboard
  { rank: uint }
  {
    session-id: uint,
    developer: principal,
    hours: uint
  }
)

;; Public Functions

;; Record a new debugging session
(define-public (record-session 
    (hours-spent uint)
    (env-var-name (string-ascii 100))
    (resolution (string-ascii 500))
    (severity uint))
  (let
    (
      (session-id (+ (var-get total-sessions) u1))
      (current-time stacks-block-height)
    )
    ;; Validate inputs
    (asserts! (> hours-spent u0) err-invalid-hours)
    (asserts! (> (len env-var-name) u0) err-invalid-input)
    (asserts! (> (len resolution) u0) err-invalid-input)
    (asserts! (<= severity u10) err-invalid-input)
    
    ;; Store session data
    (map-set debugging-sessions
      { session-id: session-id }
      {
        developer: tx-sender,
        hours-spent: hours-spent,
        env-var-name: env-var-name,
        resolution: resolution,
        timestamp: current-time,
        severity: severity
      }
    )
    
    ;; Update developer stats
    (update-developer-stats tx-sender hours-spent)
    
    ;; Update environment variable registry
    (update-env-var-registry env-var-name hours-spent current-time)
    
    ;; Update global statistics
    (var-set total-sessions session-id)
    (var-set total-hours-lost (+ (var-get total-hours-lost) hours-spent))
    (var-set total-env-vars-found (+ (var-get total-env-vars-found) u1))
    
    ;; Check if this is the longest session
    (if (> hours-spent (var-get longest-session-hours))
      (begin
        (var-set longest-session-id session-id)
        (var-set longest-session-hours hours-spent)
      )
      true
    )
    
    (ok session-id)
  )
)

;; Update developer statistics
(define-private (update-developer-stats (developer principal) (hours uint))
  (let
    (
      (current-stats (default-to 
        { session-count: u0, total-hours: u0, vars-found: u0 }
        (map-get? developer-sessions { developer: developer })
      ))
    )
    (map-set developer-sessions
      { developer: developer }
      {
        session-count: (+ (get session-count current-stats) u1),
        total-hours: (+ (get total-hours current-stats) hours),
        vars-found: (+ (get vars-found current-stats) u1)
      }
    )
  )
)

;; Update environment variable registry
(define-private (update-env-var-registry (var-name (string-ascii 100)) (hours uint) (timestamp uint))
  (let
    (
      (current-data (default-to
        { times-missing: u0, last-found-by: tx-sender, last-found-timestamp: u0, average-hours-to-find: u0 }
        (map-get? env-var-registry { var-name: var-name })
      ))
      (times-missing (get times-missing current-data))
      (current-avg (get average-hours-to-find current-data))
      (new-avg (/ (+ (* current-avg times-missing) hours) (+ times-missing u1)))
    )
    (map-set env-var-registry
      { var-name: var-name }
      {
        times-missing: (+ times-missing u1),
        last-found-by: tx-sender,
        last-found-timestamp: timestamp,
        average-hours-to-find: new-avg
      }
    )
  )
)

;; Read-Only Functions

;; Get session details
(define-read-only (get-session (session-id uint))
  (ok (map-get? debugging-sessions { session-id: session-id }))
)

;; Get developer statistics
(define-read-only (get-developer-stats (developer principal))
  (ok (map-get? developer-sessions { developer: developer }))
)

;; Get environment variable info
(define-read-only (get-env-var-info (var-name (string-ascii 100)))
  (ok (map-get? env-var-registry { var-name: var-name }))
)

;; Get total sessions recorded
(define-read-only (get-total-sessions)
  (ok (var-get total-sessions))
)

;; Get total hours lost to environment variable issues
(define-read-only (get-total-hours-lost)
  (ok (var-get total-hours-lost))
)

;; Get total environment variables found
(define-read-only (get-total-env-vars-found)
  (ok (var-get total-env-vars-found))
)

;; Get longest debugging session info
(define-read-only (get-longest-session-info)
  (ok {
    session-id: (var-get longest-session-id),
    hours: (var-get longest-session-hours)
  })
)

;; Calculate average hours per session
(define-read-only (get-average-hours-per-session)
  (let
    (
      (total-sess (var-get total-sessions))
      (total-hrs (var-get total-hours-lost))
    )
    (if (> total-sess u0)
      (ok (/ total-hrs total-sess))
      (ok u0)
    )
  )
)

;; Get contract statistics summary
(define-read-only (get-contract-summary)
  (ok {
    total-sessions: (var-get total-sessions),
    total-hours-lost: (var-get total-hours-lost),
    total-env-vars-found: (var-get total-env-vars-found),
    longest-session-id: (var-get longest-session-id),
    longest-session-hours: (var-get longest-session-hours)
  })
)
