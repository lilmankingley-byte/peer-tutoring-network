;; Peer Tutoring Network Smart Contract
;; A decentralized platform for connecting students with tutors through token-based rewards

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u100))
(define-constant err-tutor-not-found (err u101))
(define-constant err-session-not-found (err u102))
(define-constant err-invalid-parameters (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-invalid-status (err u105))
(define-constant err-rating-out-of-range (err u106))
(define-constant err-already-registered (err u107))
(define-constant err-tutor-not-active (err u108))
(define-constant err-session-not-pending (err u109))
(define-constant err-not-session-participant (err u110))

;; Data Variables
(define-data-var platform-wallet principal tx-sender)
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee
(define-data-var bonus-threshold uint u4) ;; Minimum rating for bonus (4 out of 5)
(define-data-var bonus-percentage uint u10) ;; 10% bonus for high ratings
(define-data-var session-id-nonce uint u0)
(define-data-var total-sessions-count uint u0)
(define-data-var total-platform-volume uint u0)

;; Data Maps

;; Tutor profiles with complete information
(define-map tutors
  principal
  {
    subjects: (string-ascii 256),
    hourly-rate: uint,
    is-active: bool,
    total-sessions: uint,
    total-rating-points: uint,
    rating-count: uint,
    total-earned: uint,
    registration-block: uint
  }
)

;; Tutor earnings available for withdrawal
(define-map tutor-balances
  principal
  uint
)

;; Session records
(define-map sessions
  uint
  {
    student: principal,
    tutor: principal,
    duration-hours: uint,
    total-cost: uint,
    status: (string-ascii 20),
    rating: (optional uint),
    feedback: (string-ascii 256),
    created-at: uint,
    completed-at: (optional uint)
  }
)

;; Session deposits held in escrow
(define-map session-escrow
  uint
  uint
)

;; Student session history
(define-map student-sessions
  { student: principal, index: uint }
  uint
)

(define-map student-session-count
  principal
  uint
)

;; Tutor session history
(define-map tutor-sessions
  { tutor: principal, index: uint }
  uint
)

(define-map tutor-session-count
  principal
  uint
)

;; Read-only functions

(define-read-only (get-tutor (tutor principal))
  (ok (map-get? tutors tutor))
)

(define-read-only (get-session (session-id uint))
  (ok (map-get? sessions session-id))
)

(define-read-only (get-tutor-balance (tutor principal))
  (ok (default-to u0 (map-get? tutor-balances tutor)))
)

(define-read-only (get-platform-fee)
  (ok (var-get platform-fee-percentage))
)

(define-read-only (get-platform-wallet)
  (ok (var-get platform-wallet))
)

(define-read-only (get-bonus-threshold)
  (ok (var-get bonus-threshold))
)

(define-read-only (get-total-sessions)
  (ok (var-get total-sessions-count))
)

(define-read-only (get-platform-volume)
  (ok (var-get total-platform-volume))
)

(define-read-only (calculate-average-rating (total-points uint) (rating-count uint))
  (if (is-eq rating-count u0)
    u0
    (/ (* total-points u100) rating-count)
  )
)

(define-read-only (get-tutor-average-rating (tutor principal))
  (match (map-get? tutors tutor)
    tutor-data
      (ok (calculate-average-rating 
            (get total-rating-points tutor-data)
            (get rating-count tutor-data)))
    err-tutor-not-found
  )
)

(define-read-only (get-student-session-history (student principal) (index uint))
  (ok (map-get? student-sessions { student: student, index: index }))
)

(define-read-only (get-tutor-session-history (tutor principal) (index uint))
  (ok (map-get? tutor-sessions { tutor: tutor, index: index }))
)

(define-read-only (get-session-count-for-student (student principal))
  (ok (default-to u0 (map-get? student-session-count student)))
)

(define-read-only (get-session-count-for-tutor (tutor principal))
  (ok (default-to u0 (map-get? tutor-session-count tutor)))
)

;; Private functions

(define-private (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-percentage)) u100)
)

(define-private (calculate-bonus (amount uint))
  (/ (* amount (var-get bonus-percentage)) u100)
)

(define-private (add-to-student-history (student principal) (session-id uint))
  (let
    (
      (current-count (default-to u0 (map-get? student-session-count student)))
    )
    (map-set student-sessions { student: student, index: current-count } session-id)
    (map-set student-session-count student (+ current-count u1))
    true
  )
)

(define-private (add-to-tutor-history (tutor principal) (session-id uint))
  (let
    (
      (current-count (default-to u0 (map-get? tutor-session-count tutor)))
    )
    (map-set tutor-sessions { tutor: tutor, index: current-count } session-id)
    (map-set tutor-session-count tutor (+ current-count u1))
    true
  )
)

;; Public functions

;; Administrative functions

(define-public (initialize (wallet principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (var-set platform-wallet wallet)
    (ok true)
  )
)

(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (<= new-fee u20) err-invalid-parameters) ;; Max 20% fee
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)

(define-public (update-bonus-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (and (>= new-threshold u1) (<= new-threshold u5)) err-invalid-parameters)
    (var-set bonus-threshold new-threshold)
    (ok true)
  )
)

(define-public (update-bonus-percentage (new-percentage uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (<= new-percentage u50) err-invalid-parameters) ;; Max 50% bonus
    (var-set bonus-percentage new-percentage)
    (ok true)
  )
)

;; Tutor functions

(define-public (register-tutor (subjects (string-ascii 256)) (hourly-rate uint))
  (begin
    (asserts! (> hourly-rate u0) err-invalid-parameters)
    (asserts! (> (len subjects) u0) err-invalid-parameters)
    (asserts! (is-none (map-get? tutors tx-sender)) err-already-registered)
    (map-set tutors tx-sender {
      subjects: subjects,
      hourly-rate: hourly-rate,
      is-active: true,
      total-sessions: u0,
      total-rating-points: u0,
      rating-count: u0,
      total-earned: u0,
      registration-block: stacks-block-height
    })
    (ok true)
  )
)

(define-public (update-tutor-rate (new-rate uint))
  (let
    (
      (tutor-data (unwrap! (map-get? tutors tx-sender) err-tutor-not-found))
    )
    (asserts! (> new-rate u0) err-invalid-parameters)
    (map-set tutors tx-sender (merge tutor-data { hourly-rate: new-rate }))
    (ok true)
  )
)

(define-public (update-tutor-subjects (new-subjects (string-ascii 256)))
  (let
    (
      (tutor-data (unwrap! (map-get? tutors tx-sender) err-tutor-not-found))
    )
    (asserts! (> (len new-subjects) u0) err-invalid-parameters)
    (map-set tutors tx-sender (merge tutor-data { subjects: new-subjects }))
    (ok true)
  )
)

(define-public (toggle-tutor-status)
  (let
    (
      (tutor-data (unwrap! (map-get? tutors tx-sender) err-tutor-not-found))
      (current-status (get is-active tutor-data))
    )
    (map-set tutors tx-sender (merge tutor-data { is-active: (not current-status) }))
    (ok (not current-status))
  )
)

(define-public (withdraw-earnings (amount uint))
  (let
    (
      (current-balance (default-to u0 (map-get? tutor-balances tx-sender)))
    )
    (asserts! (>= current-balance amount) err-insufficient-balance)
    (asserts! (> amount u0) err-invalid-parameters)
    (map-set tutor-balances tx-sender (- current-balance amount))
    (ok true)
  )
)

;; Student functions

(define-public (book-session (tutor principal) (duration-hours uint))
  (let
    (
      (tutor-data (unwrap! (map-get? tutors tutor) err-tutor-not-found))
      (session-id (+ (var-get session-id-nonce) u1))
      (total-cost (* (get hourly-rate tutor-data) duration-hours))
    )
    (asserts! (get is-active tutor-data) err-tutor-not-active)
    (asserts! (> duration-hours u0) err-invalid-parameters)
    (asserts! (not (is-eq tx-sender tutor)) err-invalid-parameters)
    
    ;; Create session record
    (map-set sessions session-id {
      student: tx-sender,
      tutor: tutor,
      duration-hours: duration-hours,
      total-cost: total-cost,
      status: "pending",
      rating: none,
      feedback: "",
      created-at: stacks-block-height,
      completed-at: none
    })
    
    ;; Store deposit in escrow
    (map-set session-escrow session-id total-cost)
    
    ;; Update session history
    (add-to-student-history tx-sender session-id)
    (add-to-tutor-history tutor session-id)
    
    ;; Increment session ID
    (var-set session-id-nonce session-id)
    (var-set total-sessions-count (+ (var-get total-sessions-count) u1))
    
    (ok session-id)
  )
)

(define-public (start-session (session-id uint))
  (let
    (
      (session-data (unwrap! (map-get? sessions session-id) err-session-not-found))
    )
    (asserts! (is-eq tx-sender (get tutor session-data)) err-unauthorized)
    (asserts! (is-eq (get status session-data) "pending") err-invalid-status)
    
    (map-set sessions session-id (merge session-data { status: "active" }))
    (ok true)
  )
)

(define-public (confirm-completion (session-id uint) (rating uint) (feedback (string-ascii 256)))
  (let
    (
      (session-data (unwrap! (map-get? sessions session-id) err-session-not-found))
      (tutor (get tutor session-data))
      (tutor-data (unwrap! (map-get? tutors tutor) err-tutor-not-found))
      (escrow-amount (unwrap! (map-get? session-escrow session-id) err-session-not-found))
      (platform-fee (calculate-platform-fee escrow-amount))
      (base-payment (- escrow-amount platform-fee))
      (bonus-amount (if (>= rating (var-get bonus-threshold))
                      (calculate-bonus base-payment)
                      u0))
      (total-payment (+ base-payment bonus-amount))
      (current-balance (default-to u0 (map-get? tutor-balances tutor)))
    )
    (asserts! (is-eq tx-sender (get student session-data)) err-unauthorized)
    (asserts! (or (is-eq (get status session-data) "pending") 
                  (is-eq (get status session-data) "active")) 
              err-invalid-status)
    (asserts! (and (>= rating u1) (<= rating u5)) err-rating-out-of-range)
    
    ;; Update session
    (map-set sessions session-id (merge session-data {
      status: "completed",
      rating: (some rating),
      feedback: feedback,
      completed-at: (some stacks-block-height)
    }))
    
    ;; Clear escrow
    (map-delete session-escrow session-id)
    
    ;; Update tutor balance
    (map-set tutor-balances tutor (+ current-balance total-payment))
    
    ;; Update tutor stats
    (map-set tutors tutor (merge tutor-data {
      total-sessions: (+ (get total-sessions tutor-data) u1),
      total-rating-points: (+ (get total-rating-points tutor-data) rating),
      rating-count: (+ (get rating-count tutor-data) u1),
      total-earned: (+ (get total-earned tutor-data) total-payment)
    }))
    
    ;; Update platform stats
    (var-set total-platform-volume (+ (var-get total-platform-volume) escrow-amount))
    
    (ok total-payment)
  )
)

(define-public (cancel-session (session-id uint))
  (let
    (
      (session-data (unwrap! (map-get? sessions session-id) err-session-not-found))
      (escrow-amount (unwrap! (map-get? session-escrow session-id) err-session-not-found))
    )
    (asserts! (is-eq tx-sender (get student session-data)) err-unauthorized)
    (asserts! (is-eq (get status session-data) "pending") err-session-not-pending)
    
    ;; Update session status
    (map-set sessions session-id (merge session-data {
      status: "cancelled",
      completed-at: (some stacks-block-height)
    }))
    
    ;; Clear escrow (refund to student)
    (map-delete session-escrow session-id)
    
    (ok escrow-amount)
  )
)

(define-public (file-dispute (session-id uint) (reason (string-ascii 256)))
  (let
    (
      (session-data (unwrap! (map-get? sessions session-id) err-session-not-found))
    )
    (asserts! (or (is-eq tx-sender (get student session-data))
                  (is-eq tx-sender (get tutor session-data)))
              err-not-session-participant)
    (asserts! (not (is-eq (get status session-data) "completed")) err-invalid-status)
    (asserts! (not (is-eq (get status session-data) "cancelled")) err-invalid-status)
    
    (map-set sessions session-id (merge session-data {
      status: "disputed",
      feedback: reason
    }))
    
    (ok true)
  )
)

(define-public (resolve-dispute (session-id uint) (refund-to-student bool))
  (let
    (
      (session-data (unwrap! (map-get? sessions session-id) err-session-not-found))
      (escrow-amount (unwrap! (map-get? session-escrow session-id) err-session-not-found))
      (tutor (get tutor session-data))
      (current-balance (default-to u0 (map-get? tutor-balances tutor)))
    )
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (is-eq (get status session-data) "disputed") err-invalid-status)
    
    (if refund-to-student
      (begin
        ;; Refund to student
        (map-set sessions session-id (merge session-data { status: "refunded" }))
        (map-delete session-escrow session-id)
        (ok "refunded")
      )
      (begin
        ;; Pay tutor (minus platform fee)
        (let
          (
            (platform-fee (calculate-platform-fee escrow-amount))
            (tutor-payment (- escrow-amount platform-fee))
          )
          (map-set sessions session-id (merge session-data { status: "completed" }))
          (map-delete session-escrow session-id)
          (map-set tutor-balances tutor (+ current-balance tutor-payment))
          (ok "paid-to-tutor")
        )
      )
    )
  )
)

;; title: tutoring-platform
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

