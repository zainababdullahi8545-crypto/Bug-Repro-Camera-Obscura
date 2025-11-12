;; title: heisenbug-time-freezer
;; version: 1.0.0
;; summary: Captures bugs only while the log level is INFO
;; description: Specializes in detecting and freezing time-sensitive bugs that appear
;;              under specific logging conditions or observation states

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-frozen (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-invalid-log-level (err u205))
(define-constant err-time-window-expired (err u206))

;; Log level constants
(define-constant log-level-trace u0)
(define-constant log-level-debug u1)
(define-constant log-level-info u2)
(define-constant log-level-warn u3)
(define-constant log-level-error u4)
(define-constant log-level-fatal u5)

;; Data Variables
(define-data-var bug-state-counter uint u0)
(define-data-var observation-counter uint u0)
(define-data-var active-log-level uint log-level-info)
(define-data-var time-freeze-enabled bool true)
(define-data-var observation-window-blocks uint u144) ;; ~24 hours in blocks

;; Data Maps
(define-map bug-states
  { state-id: uint }
  {
    observer: principal,
    bug-signature: (string-ascii 64),
    log-level: uint,
    timestamp: uint,
    frozen-at-block: uint,
    stack-trace: (string-utf8 512),
    variables-state: (string-utf8 256),
    is-frozen: bool,
    observation-count: uint
  }
)

(define-map observations
  { observation-id: uint }
  {
    state-id: uint,
    observer: principal,
    observed-at: uint,
    log-level-at-observation: uint,
    bug-reproduced: bool,
    notes: (string-utf8 256)
  }
)

(define-map log-level-bugs
  { log-level: uint, index: uint }
  { state-id: uint }
)

(define-map log-level-count
  { log-level: uint }
  { count: uint }
)

(define-map temporal-snapshots
  { snapshot-id: uint }
  {
    state-id: uint,
    stacks-block-height: uint,
    time-offset: uint,
    context-hash: (string-ascii 64),
    preserved-state: (string-utf8 512)
  }
)

(define-map observer-stats
  { observer: principal }
  {
    total-observations: uint,
    bugs-frozen: uint,
    last-observation: uint
  }
)

;; Private Functions

(define-private (is-valid-log-level (level uint))
  (and (>= level log-level-trace) (<= level log-level-fatal))
)

(define-private (is-within-observation-window (frozen-block uint))
  (let
    (
      (current-block stacks-block-height)
      (window (var-get observation-window-blocks))
    )
    (<= (- current-block frozen-block) window)
  )
)

(define-private (increment-state-counter)
  (let ((current (var-get bug-state-counter)))
    (var-set bug-state-counter (+ current u1))
    current
  )
)

(define-private (increment-observation-counter)
  (let ((current (var-get observation-counter)))
    (var-set observation-counter (+ current u1))
    current
  )
)

(define-private (update-observer-stats (observer principal) (frozen bool))
  (let
    (
      (stats (default-to 
               { total-observations: u0, bugs-frozen: u0, last-observation: u0 }
               (map-get? observer-stats { observer: observer })))
    )
    (map-set observer-stats
      { observer: observer }
      {
        total-observations: (+ (get total-observations stats) u1),
        bugs-frozen: (if frozen (+ (get bugs-frozen stats) u1) (get bugs-frozen stats)),
        last-observation: stacks-block-height
      }
    )
  )
)

;; Public Functions

;; Freeze a bug state at current log level
(define-public (freeze-bug-state
    (bug-signature (string-ascii 64))
    (stack-trace (string-utf8 512))
    (variables-state (string-utf8 256)))
  (let
    (
      (state-id (increment-state-counter))
      (current-log-level (var-get active-log-level))
      (level-count (default-to { count: u0 } 
                     (map-get? log-level-count { log-level: current-log-level })))
    )
    (asserts! (var-get time-freeze-enabled) err-invalid-input)
    (asserts! (> (len bug-signature) u0) err-invalid-input)
    (asserts! (> (len stack-trace) u0) err-invalid-input)
    
    (map-set bug-states
      { state-id: state-id }
      {
        observer: tx-sender,
        bug-signature: bug-signature,
        log-level: current-log-level,
        timestamp: stacks-block-height,
        frozen-at-block: stacks-block-height,
        stack-trace: stack-trace,
        variables-state: variables-state,
        is-frozen: true,
        observation-count: u0
      }
    )
    
    (map-set log-level-bugs
      { log-level: current-log-level, index: (get count level-count) }
      { state-id: state-id }
    )
    
    (map-set log-level-count
      { log-level: current-log-level }
      { count: (+ (get count level-count) u1) }
    )
    
    (update-observer-stats tx-sender true)
    
    (ok state-id)
  )
)

;; Record an observation of a frozen bug
(define-public (observe-bug-state
    (state-id uint)
    (bug-reproduced bool)
    (notes (string-utf8 256)))
  (let
    (
      (observation-id (increment-observation-counter))
      (state-data (unwrap! (map-get? bug-states { state-id: state-id }) err-not-found))
      (current-log-level (var-get active-log-level))
    )
    (asserts! (get is-frozen state-data) err-not-found)
    (asserts! (is-within-observation-window (get frozen-at-block state-data)) 
              err-time-window-expired)
    
    (map-set observations
      { observation-id: observation-id }
      {
        state-id: state-id,
        observer: tx-sender,
        observed-at: stacks-block-height,
        log-level-at-observation: current-log-level,
        bug-reproduced: bug-reproduced,
        notes: notes
      }
    )
    
    (map-set bug-states
      { state-id: state-id }
      (merge state-data { observation-count: (+ (get observation-count state-data) u1) })
    )
    
    (update-observer-stats tx-sender false)
    
    (ok observation-id)
  )
)

;; Create a temporal snapshot of a bug state
(define-public (create-temporal-snapshot
    (state-id uint)
    (time-offset uint)
    (context-hash (string-ascii 64))
    (preserved-state (string-utf8 512)))
  (let
    (
      (snapshot-id (var-get observation-counter))
      (state-data (unwrap! (map-get? bug-states { state-id: state-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get observer state-data)) err-unauthorized)
    (asserts! (> (len context-hash) u0) err-invalid-input)
    
    (map-set temporal-snapshots
      { snapshot-id: snapshot-id }
      {
        state-id: state-id,
        stacks-block-height: stacks-block-height,
        time-offset: time-offset,
        context-hash: context-hash,
        preserved-state: preserved-state
      }
    )
    
    (ok snapshot-id)
  )
)

;; Unfreeze a bug state
(define-public (unfreeze-bug-state (state-id uint))
  (let
    (
      (state-data (unwrap! (map-get? bug-states { state-id: state-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get observer state-data))
                  (is-eq tx-sender contract-owner)) err-unauthorized)
    (asserts! (get is-frozen state-data) err-not-found)
    
    (map-set bug-states
      { state-id: state-id }
      (merge state-data { is-frozen: false })
    )
    
    (ok true)
  )
)

;; Set the active log level
(define-public (set-log-level (level uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-valid-log-level level) err-invalid-log-level)
    (var-set active-log-level level)
    (ok level)
  )
)

;; Set observation window in blocks
(define-public (set-observation-window (blocks uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> blocks u0) err-invalid-input)
    (var-set observation-window-blocks blocks)
    (ok blocks)
  )
)

;; Toggle time freeze capability
(define-public (toggle-time-freeze)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set time-freeze-enabled (not (var-get time-freeze-enabled)))
    (ok (var-get time-freeze-enabled))
  )
)

;; Read-Only Functions

;; Get bug state details
(define-read-only (get-bug-state (state-id uint))
  (map-get? bug-states { state-id: state-id })
)

;; Get observation details
(define-read-only (get-observation (observation-id uint))
  (map-get? observations { observation-id: observation-id })
)

;; Get temporal snapshot
(define-read-only (get-temporal-snapshot (snapshot-id uint))
  (map-get? temporal-snapshots { snapshot-id: snapshot-id })
)

;; Get bugs by log level and index
(define-read-only (get-bug-by-log-level (log-level uint) (index uint))
  (map-get? log-level-bugs { log-level: log-level, index: index })
)

;; Get count of bugs at log level
(define-read-only (get-log-level-bug-count (log-level uint))
  (default-to { count: u0 } (map-get? log-level-count { log-level: log-level }))
)

;; Get observer statistics
(define-read-only (get-observer-stats (observer principal))
  (map-get? observer-stats { observer: observer })
)

;; Get current active log level
(define-read-only (get-active-log-level)
  (ok (var-get active-log-level))
)

;; Get observation window
(define-read-only (get-observation-window)
  (ok (var-get observation-window-blocks))
)

;; Check if time freeze is enabled
(define-read-only (is-time-freeze-enabled)
  (ok (var-get time-freeze-enabled))
)

;; Get total frozen bug states
(define-read-only (get-total-frozen-states)
  (ok (var-get bug-state-counter))
)

;; Get total observations
(define-read-only (get-total-observations)
  (ok (var-get observation-counter))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; Check if bug state is still in observation window
(define-read-only (check-observation-window (state-id uint))
  (match (map-get? bug-states { state-id: state-id })
    state-data (ok (is-within-observation-window (get frozen-at-block state-data)))
    err-not-found
  )
)

