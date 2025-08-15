;; Fitness Challenge Smart Contract
;; Define trait for reward token
(define-trait token-standard-trait
  (
    (transfer (uint principal (optional (buff 34))) (response bool uint))
  )
)

;; Define data structures
(define-data-var total-events-count uint u0)
(define-data-var prize-token-contract-address principal tx-sender) ;; Reward token contract address
(define-data-var prize-token-amount uint u100) ;; Reward amount in tokens

;; Constants for validation
(define-constant MIN_TARGET u1)
(define-constant MAX_TARGET u1000000) ;; 1 million steps/calories/etc
(define-constant MIN_TIMESPAN u1440) ;; Minimum 1 day (in blocks)
(define-constant MAX_TIMESPAN u525600) ;; Maximum 1 year (in blocks)
(define-constant MAX_ADVANCEMENT u1000000) ;; Maximum progress value
(define-constant ERR_INVALID_EVENT (err u10)) ;; Moved up for clarity

(define-map events
  { event-id: uint }
  {
    organizer: principal,
    target: uint,
    begin-time: uint,
    finish-time: uint,
    members: (list 50 principal),
    winners: (list 50 principal)
  }
)

(define-map member-advancement
  { member: principal, event-id: uint }
  uint ;; Progress value (e.g., steps, calories burned)
)

;; Error codes
(define-constant ERR_NOT_BEGUN (err u1))
(define-constant ERR_FINISHED (err u2))
(define-constant ERR_ALREADY_MEMBER (err u3))
(define-constant ERR_NOT_MEMBER (err u4))
(define-constant ERR_TARGET_NOT_REACHED (err u5))
(define-constant ERR_TRANSFER_FAILED (err u6))
(define-constant ERR_INVALID_TARGET (err u7))
(define-constant ERR_INVALID_TIMESPAN (err u8))
(define-constant ERR_INVALID_ADVANCEMENT (err u9))
(define-constant ERR_INVALID_TOKEN (err u11))

;; Create a new fitness challenge
(define-public (create-challenge (target uint) (begin-time uint) (finish-time uint))
  (let
    (
      (new-event-id (+ (var-get total-events-count) u1))
      (calculated-timespan (- finish-time begin-time))
    )
    ;; Validate inputs
    (asserts! (and (>= target MIN_TARGET) (<= target MAX_TARGET)) ERR_INVALID_TARGET)
    (asserts! (>= begin-time block-height) ERR_NOT_BEGUN)
    (asserts! (and (>= calculated-timespan MIN_TIMESPAN) (<= calculated-timespan MAX_TIMESPAN)) ERR_INVALID_TIMESPAN)
    
    (map-set events
      { event-id: new-event-id }
      {
        organizer: tx-sender,
        target: target,
        begin-time: begin-time,
        finish-time: finish-time,
        members: (list tx-sender),
        winners: (list)
      }
    )
    (var-set total-events-count new-event-id)
    (ok new-event-id)
  )
)

;; Join an existing fitness challenge
(define-public (join-challenge (event-id uint))
  (let
    (
      (current-event-count (var-get total-events-count))
    )
    ;; Validate event-id
    (asserts! (<= event-id current-event-count) ERR_INVALID_EVENT)
    (let ((retrieved-event (unwrap! (map-get? events { event-id: event-id }) ERR_INVALID_EVENT)))
      (asserts! (>= block-height (get begin-time retrieved-event)) ERR_NOT_BEGUN)
      (asserts! (< block-height (get finish-time retrieved-event)) ERR_FINISHED)
      (asserts! (not (contains? (get members retrieved-event) tx-sender)) ERR_ALREADY_MEMBER)
      (map-set events
        { event-id: event-id }
        (merge retrieved-event
          { members: (unwrap-panic (as-max-len? (append (get members retrieved-event) tx-sender) u50)) }
        )
      )
      (ok true)
    )
  )
)

;; Submit progress for a challenge
(define-public (submit-progress (event-id uint) (advancement uint))
  (let
    (
      (current-event-count (var-get total-events-count))
    )
    ;; Validate inputs
    (asserts! (<= event-id current-event-count) ERR_INVALID_EVENT)
    (asserts! (<= advancement MAX_ADVANCEMENT) ERR_INVALID_ADVANCEMENT)
    
    (let ((retrieved-event (unwrap! (map-get? events { event-id: event-id }) ERR_INVALID_EVENT)))
      (asserts! (>= block-height (get begin-time retrieved-event)) ERR_NOT_BEGUN)
      (asserts! (< block-height (get finish-time retrieved-event)) ERR_FINISHED)
      (asserts! (contains? (get members retrieved-event) tx-sender) ERR_NOT_MEMBER)
      (map-set member-advancement { member: tx-sender, event-id: event-id } advancement)
      (ok true)
    )
  )
)

;; Validate reward token contract
(define-private (validate-prize-token (prize-token-contract <token-standard-trait>))
  (is-eq (contract-of prize-token-contract) (var-get prize-token-contract-address))
)

;; Claim reward for completing a challenge
(define-public (claim-reward (event-id uint) (prize-token-contract <token-standard-trait>))
  (let
    (
      (current-event-count (var-get total-events-count))
    )
    ;; Validate event-id and reward token
    (asserts! (<= event-id current-event-count) ERR_INVALID_EVENT)
    (asserts! (validate-prize-token prize-token-contract) ERR_INVALID_TOKEN)
    
    (let ((retrieved-event (unwrap! (map-get? events { event-id: event-id }) ERR_INVALID_EVENT)))
      (asserts! (>= block-height (get finish-time retrieved-event)) ERR_FINISHED)
      (asserts! (contains? (get members retrieved-event) tx-sender) ERR_NOT_MEMBER)
      (let ((member-advancement-value (unwrap! (map-get? member-advancement { member: tx-sender, event-id: event-id }) ERR_TARGET_NOT_REACHED)))
        (asserts! (>= member-advancement-value (get target retrieved-event)) ERR_TARGET_NOT_REACHED)
        (map-set events
          { event-id: event-id }
          (merge retrieved-event
            { winners: (unwrap-panic (as-max-len? (append (get winners retrieved-event) tx-sender) u50)) }
          )
        )
        (match (contract-call? prize-token-contract transfer (var-get prize-token-amount) tx-sender none)
          success (ok true)
          error ERR_TRANSFER_FAILED)
      )
    )
  )
)

;; Helper function to check if a principal is in a list
(define-private (contains? (member-list (list 50 principal)) (target-member principal))
  (is-some (index-of member-list target-member))
)

;; Read-only function to get challenge details
(define-read-only (get-challenge-details (event-id uint))
  (let
    (
      (current-event-count (var-get total-events-count))
    )
    (if (<= event-id current-event-count)
      (map-get? events { event-id: event-id })
      none
    )
  )
)

;; Read-only function to get user progress
(define-read-only (get-user-progress (member principal) (event-id uint))
  (let
    (
      (current-event-count (var-get total-events-count))
    )
    (if (<= event-id current-event-count)
      (map-get? member-advancement { member: member, event-id: event-id })
      none
    )
  )
)