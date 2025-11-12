;; title: works-on-my-machine-emulator
;; version: 1.0.0
;; summary: Faithfully replicates the unhelpful state
;; description: Captures and manages environment configurations and machine states
;;              to help developers reproduce "works on my machine" scenarios

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-state (err u105))

;; Data Variables
(define-data-var environment-counter uint u0)
(define-data-var bug-report-counter uint u0)
(define-data-var total-reproductions uint u0)
(define-data-var system-active bool true)

;; Data Maps
(define-map environments
  { env-id: uint }
  {
    owner: principal,
    env-hash: (string-ascii 64),
    os-type: (string-ascii 20),
    os-version: (string-ascii 20),
    runtime-version: (string-ascii 20),
    architecture: (string-ascii 10),
    created-at: uint,
    last-updated: uint,
    is-active: bool
  }
)

(define-map bug-reports
  { bug-id: uint }
  {
    reporter: principal,
    env-id: uint,
    bug-hash: (string-ascii 64),
    severity: (string-ascii 10),
    description: (string-utf8 256),
    reproduction-steps: (string-utf8 512),
    reported-at: uint,
    reproduced-count: uint,
    verified: bool
  }
)

(define-map reproduction-attempts
  { attempt-id: uint }
  {
    bug-id: uint,
    env-id: uint,
    developer: principal,
    success: bool,
    attempted-at: uint,
    notes: (string-utf8 256)
  }
)

(define-map user-environments
  { user: principal, index: uint }
  { env-id: uint }
)

(define-map user-env-count
  { user: principal }
  { count: uint }
)

;; Private Functions
(define-private (is-valid-hash (hash (string-ascii 64)))
  (> (len hash) u0)
)

(define-private (is-valid-string (str (string-ascii 64)))
  (and (> (len str) u0) (<= (len str) u64))
)

(define-private (increment-env-counter)
  (let ((current (var-get environment-counter)))
    (var-set environment-counter (+ current u1))
    current
  )
)

(define-private (increment-bug-counter)
  (let ((current (var-get bug-report-counter)))
    (var-set bug-report-counter (+ current u1))
    current
  )
)

;; Public Functions

;; Register a new environment configuration
(define-public (register-environment
    (env-hash (string-ascii 64))
    (os-type (string-ascii 20))
    (os-version (string-ascii 20))
    (runtime-version (string-ascii 20))
    (architecture (string-ascii 10)))
  (let
    (
      (env-id (increment-env-counter))
      (caller tx-sender)
      (user-count (default-to { count: u0 } (map-get? user-env-count { user: caller })))
    )
    (asserts! (var-get system-active) err-invalid-state)
    (asserts! (is-valid-hash env-hash) err-invalid-input)
    (asserts! (> (len os-type) u0) err-invalid-input)
    
    (map-set environments
      { env-id: env-id }
      {
        owner: caller,
        env-hash: env-hash,
        os-type: os-type,
        os-version: os-version,
        runtime-version: runtime-version,
        architecture: architecture,
        created-at: stacks-block-height,
        last-updated: stacks-block-height,
        is-active: true
      }
    )
    
    (map-set user-environments
      { user: caller, index: (get count user-count) }
      { env-id: env-id }
    )
    
    (map-set user-env-count
      { user: caller }
      { count: (+ (get count user-count) u1) }
    )
    
    (ok env-id)
  )
)

;; Submit a bug report with environment details
(define-public (submit-bug-report
    (env-id uint)
    (bug-hash (string-ascii 64))
    (severity (string-ascii 10))
    (description (string-utf8 256))
    (reproduction-steps (string-utf8 512)))
  (let
    (
      (bug-id (increment-bug-counter))
      (env-data (map-get? environments { env-id: env-id }))
    )
    (asserts! (var-get system-active) err-invalid-state)
    (asserts! (is-some env-data) err-not-found)
    (asserts! (is-valid-hash bug-hash) err-invalid-input)
    (asserts! (> (len description) u0) err-invalid-input)
    
    (map-set bug-reports
      { bug-id: bug-id }
      {
        reporter: tx-sender,
        env-id: env-id,
        bug-hash: bug-hash,
        severity: severity,
        description: description,
        reproduction-steps: reproduction-steps,
        reported-at: stacks-block-height,
        reproduced-count: u0,
        verified: false
      }
    )
    
    (ok bug-id)
  )
)

;; Record a reproduction attempt
(define-public (record-reproduction
    (bug-id uint)
    (env-id uint)
    (success bool)
    (notes (string-utf8 256)))
  (let
    (
      (attempt-id (var-get total-reproductions))
      (bug-data (unwrap! (map-get? bug-reports { bug-id: bug-id }) err-not-found))
      (env-data (unwrap! (map-get? environments { env-id: env-id }) err-not-found))
    )
    (asserts! (var-get system-active) err-invalid-state)
    
    (map-set reproduction-attempts
      { attempt-id: attempt-id }
      {
        bug-id: bug-id,
        env-id: env-id,
        developer: tx-sender,
        success: success,
        attempted-at: stacks-block-height,
        notes: notes
      }
    )
    
    (if success
      (map-set bug-reports
        { bug-id: bug-id }
        (merge bug-data { reproduced-count: (+ (get reproduced-count bug-data) u1) })
      )
      true
    )
    
    (var-set total-reproductions (+ attempt-id u1))
    (ok attempt-id)
  )
)

;; Verify a bug report
(define-public (verify-bug (bug-id uint))
  (let
    (
      (bug-data (unwrap! (map-get? bug-reports { bug-id: bug-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) 
                  (is-eq tx-sender (get reporter bug-data))) err-unauthorized)
    
    (map-set bug-reports
      { bug-id: bug-id }
      (merge bug-data { verified: true })
    )
    
    (ok true)
  )
)

;; Update environment status
(define-public (update-environment-status (env-id uint) (is-active bool))
  (let
    (
      (env-data (unwrap! (map-get? environments { env-id: env-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner env-data)) err-unauthorized)
    
    (map-set environments
      { env-id: env-id }
      (merge env-data { is-active: is-active, last-updated: stacks-block-height })
    )
    
    (ok true)
  )
)

;; Toggle system active state (owner only)
(define-public (toggle-system-state)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set system-active (not (var-get system-active)))
    (ok (var-get system-active))
  )
)

;; Read-Only Functions

;; Get environment details
(define-read-only (get-environment (env-id uint))
  (map-get? environments { env-id: env-id })
)

;; Get bug report details
(define-read-only (get-bug-report (bug-id uint))
  (map-get? bug-reports { bug-id: bug-id })
)

;; Get reproduction attempt details
(define-read-only (get-reproduction-attempt (attempt-id uint))
  (map-get? reproduction-attempts { attempt-id: attempt-id })
)

;; Get user's environment count
(define-read-only (get-user-env-count (user principal))
  (default-to { count: u0 } (map-get? user-env-count { user: user }))
)

;; Get user's specific environment by index
(define-read-only (get-user-environment (user principal) (index uint))
  (map-get? user-environments { user: user, index: index })
)

;; Get total environments registered
(define-read-only (get-total-environments)
  (ok (var-get environment-counter))
)

;; Get total bug reports
(define-read-only (get-total-bug-reports)
  (ok (var-get bug-report-counter))
)

;; Get total reproduction attempts
(define-read-only (get-total-reproductions)
  (ok (var-get total-reproductions))
)

;; Check if system is active
(define-read-only (is-system-active)
  (ok (var-get system-active))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

