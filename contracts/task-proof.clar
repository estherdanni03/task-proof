;; TaskProof - Proof-of-Productivity Smart Contract
;; A decentralized system for tracking gig work and building reputation
;; Version 1.0

;; =================================
;; CONSTANTS
;; =================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-TASK-NOT-FOUND (err u101))
(define-constant ERR-TASK-ALREADY-CLAIMED (err u102))
(define-constant ERR-TASK-NOT-CLAIMED (err u103))
(define-constant ERR-TASK-ALREADY-COMPLETED (err u104))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u105))
(define-constant ERR-INVALID-RATING (err u106))
(define-constant ERR-ALREADY-REVIEWED (err u107))
(define-constant ERR-DEADLINE-PASSED (err u108))
(define-constant ERR-MILESTONE-NOT-FOUND (err u109))
(define-constant ERR-USER-NOT-FOUND (err u110))

;; Task status constants
(define-constant STATUS-OPEN u0)
(define-constant STATUS-CLAIMED u1)
(define-constant STATUS-IN-PROGRESS u2)
(define-constant STATUS-COMPLETED u3)
(define-constant STATUS-REVIEWED u4)
(define-constant STATUS-CANCELLED u5)

;; Rating scale (1-5 stars)
(define-constant MIN-RATING u1)
(define-constant MAX-RATING u5)

;; Maximum values
(define-constant MAX-TITLE-LENGTH u100)
(define-constant MAX-DESCRIPTION-LENGTH u500)
(define-constant MAX-MILESTONES u10)

;; =================================
;; DATA STRUCTURES
;; =================================

;; Task counter for unique IDs
(define-data-var task-counter uint u0)

;; Milestone counter for unique IDs
(define-data-var milestone-counter uint u0)

;; User profiles map
(define-map user-profiles
  { user: principal }
  {
    reputation-score: uint,
    total-tasks: uint,
    completed-tasks: uint,
    total-earnings: uint,
    join-timestamp: uint,
    is-active: bool
  }
)

;; Tasks map - stores all task information
(define-map tasks
  { task-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    client: principal,
    worker: (optional principal),
    status: uint,
    payment-amount: uint,
    deadline: uint,
    created-at: uint,
    claimed-at: (optional uint),
    completed-at: (optional uint),
    category: (string-ascii 50),
    skills-required: (string-ascii 200)
  }
)

;; Task reviews map
(define-map task-reviews
  { task-id: uint }
  {
    reviewer: principal,
    rating: uint,
    feedback: (string-ascii 300),
    reviewed-at: uint
  }
)

;; Task milestones map
(define-map task-milestones
  { milestone-id: uint }
  {
    task-id: uint,
    title: (string-ascii 100),
    description: (string-ascii 200),
    status: uint,
    completed-at: (optional uint)
  }
)

;; Payment escrow map
(define-map payment-escrow
  { task-id: uint }
  {
    amount: uint,
    is-locked: bool,
    released: bool
  }
)

;; User task history tracking
(define-map user-task-history
  { user: principal, task-id: uint }
  {
    role: (string-ascii 10), ;; "client" or "worker"
    status: uint,
    timestamp: uint
  }
)

;; =================================
;; PRIVATE FUNCTIONS
;; =================================

;; Calculate reputation score based on completed tasks and ratings
(define-private (calculate-reputation (user principal))
  (let (
    (user-data (unwrap! (map-get? user-profiles { user: user }) u0))
    (completed (get completed-tasks user-data))
    (total (get total-tasks user-data))
    (current-rep (get reputation-score user-data))
  )
    (if (> total u0)
      (+ current-rep (/ (* completed u100) total))
      u0
    )
  )
)

;; Validate task parameters
(define-private (is-valid-task-params (title (string-ascii 100)) (description (string-ascii 500)) (payment uint))
  (and 
    (> (len title) u0)
    (> (len description) u0)
    (> payment u0)
  )
)

;; Check if user exists, create if not
(define-private (ensure-user-exists (user principal))
  (match (map-get? user-profiles { user: user })
    existing-user true
    (map-set user-profiles 
      { user: user }
      {
        reputation-score: u100,
        total-tasks: u0,
        completed-tasks: u0,
        total-earnings: u0,
        join-timestamp: stacks-block-height,
        is-active: true
      }
    )
  )
)

;; Update user task statistics
(define-private (update-user-stats (user principal) (completed bool))
  (let (
    (user-data (unwrap! (map-get? user-profiles { user: user }) false))
  )
    (map-set user-profiles
      { user: user }
      (merge user-data {
        total-tasks: (+ (get total-tasks user-data) u1),
        completed-tasks: (if completed 
          (+ (get completed-tasks user-data) u1)
          (get completed-tasks user-data)
        )
      })
    )
  )
)

;; =================================
;; PUBLIC FUNCTIONS
;; =================================

;; Create a new task
(define-public (create-task 
    (title (string-ascii 100))
    (description (string-ascii 500))
    (payment-amount uint)
    (deadline uint)
    (category (string-ascii 50))
    (skills-required (string-ascii 200))
  )
  (let (
    (task-id (+ (var-get task-counter) u1))
    (client tx-sender)
  )
    ;; Validate parameters
    (asserts! (is-valid-task-params title description payment-amount) (err u400))
    (asserts! (> deadline stacks-block-height) (err u401))
    
    ;; Ensure user profile exists
    (ensure-user-exists client)
    
    ;; Create the task
    (map-set tasks
      { task-id: task-id }
      {
        title: title,
        description: description,
        client: client,
        worker: none,
        status: STATUS-OPEN,
        payment-amount: payment-amount,
        deadline: deadline,
        created-at: stacks-block-height,
        claimed-at: none,
        completed-at: none,
        category: category,
        skills-required: skills-required
      }
    )
    
    ;; Set up payment escrow
    (map-set payment-escrow
      { task-id: task-id }
      {
        amount: payment-amount,
        is-locked: true,
        released: false
      }
    )
    
    ;; Update task counter
    (var-set task-counter task-id)
    
    ;; Add to user history
    (map-set user-task-history
      { user: client, task-id: task-id }
      {
        role: "client",
        status: STATUS-OPEN,
        timestamp: stacks-block-height
      }
    )
    
    (ok task-id)
  )
)

;; Worker claims a task
(define-public (claim-task (task-id uint))
  (let (
    (task (unwrap! (map-get? tasks { task-id: task-id }) ERR-TASK-NOT-FOUND))
    (worker tx-sender)
  )
    ;; Validate task can be claimed
    (asserts! (is-eq (get status task) STATUS-OPEN) ERR-TASK-ALREADY-CLAIMED)
    (asserts! (> (get deadline task) stacks-block-height) ERR-DEADLINE-PASSED)
    (asserts! (not (is-eq (get client task) worker)) ERR-NOT-AUTHORIZED)
    
    ;; Ensure worker profile exists
    (ensure-user-exists worker)
    
    ;; Update task with worker and status
    (map-set tasks
      { task-id: task-id }
      (merge task {
        worker: (some worker),
        status: STATUS-CLAIMED,
        claimed-at: (some stacks-block-height)
      })
    )
    
    ;; Add to worker's history
    (map-set user-task-history
      { user: worker, task-id: task-id }
      {
        role: "worker",
        status: STATUS-CLAIMED,
        timestamp: stacks-block-height
      }
    )
    
    (ok true)
  )
)

;; Start working on a claimed task
(define-public (start-task (task-id uint))
  (let (
    (task (unwrap! (map-get? tasks { task-id: task-id }) ERR-TASK-NOT-FOUND))
  )
    ;; Validate authorization and status
    (asserts! (is-eq (some tx-sender) (get worker task)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status task) STATUS-CLAIMED) ERR-TASK-NOT-CLAIMED)
    
    ;; Update task status to in-progress
    (map-set tasks
      { task-id: task-id }
      (merge task { status: STATUS-IN-PROGRESS })
    )
    
    (ok true)
  )
)

;; Worker completes a task
(define-public (complete-task (task-id uint))
  (let (
    (task (unwrap! (map-get? tasks { task-id: task-id }) ERR-TASK-NOT-FOUND))
    (worker (unwrap! (get worker task) ERR-TASK-NOT-CLAIMED))
  )
    ;; Validate authorization and status
    (asserts! (is-eq tx-sender worker) ERR-NOT-AUTHORIZED)
    (asserts! (or (is-eq (get status task) STATUS-CLAIMED) 
                  (is-eq (get status task) STATUS-IN-PROGRESS)) ERR-TASK-ALREADY-COMPLETED)
    
    ;; Update task status and completion time
    (map-set tasks
      { task-id: task-id }
      (merge task {
        status: STATUS-COMPLETED,
        completed-at: (some stacks-block-height)
      })
    )
    
    ;; Update worker statistics
    (update-user-stats worker true)
    
    (ok true)
  )
)

;; Client reviews completed task
(define-public (review-task (task-id uint) (rating uint) (feedback (string-ascii 300)))
  (let (
    (task (unwrap! (map-get? tasks { task-id: task-id }) ERR-TASK-NOT-FOUND))
    (client (get client task))
    (worker (unwrap! (get worker task) ERR-TASK-NOT-CLAIMED))
  )
    ;; Validate authorization and parameters
    (asserts! (is-eq tx-sender client) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status task) STATUS-COMPLETED) (err u402))
    (asserts! (and (>= rating MIN-RATING) (<= rating MAX-RATING)) ERR-INVALID-RATING)
    (asserts! (is-none (map-get? task-reviews { task-id: task-id })) ERR-ALREADY-REVIEWED)
    
    ;; Create review
    (map-set task-reviews
      { task-id: task-id }
      {
        reviewer: client,
        rating: rating,
        feedback: feedback,
        reviewed-at: stacks-block-height
      }
    )
    
    ;; Update task status
    (map-set tasks
      { task-id: task-id }
      (merge task { status: STATUS-REVIEWED })
    )
    
    ;; Update worker's reputation
    (let (
      (worker-data (unwrap! (map-get? user-profiles { user: worker }) ERR-USER-NOT-FOUND))
      (new-rep (calculate-reputation worker))
    )
      (map-set user-profiles
        { user: worker }
        (merge worker-data {
          reputation-score: new-rep,
          total-earnings: (+ (get total-earnings worker-data) (get payment-amount task))
        })
      )
    )
    
    ;; Release payment from escrow
    (map-set payment-escrow
      { task-id: task-id }
      {
        amount: (get payment-amount task),
        is-locked: false,
        released: true
      }
    )
    
    (ok true)
  )
)

;; Add milestone to a task
(define-public (add-milestone 
    (task-id uint) 
    (title (string-ascii 100)) 
    (description (string-ascii 200))
  )
  (let (
    (task (unwrap! (map-get? tasks { task-id: task-id }) ERR-TASK-NOT-FOUND))
    (milestone-id (+ (var-get milestone-counter) u1))
  )
    ;; Validate authorization
    (asserts! (or (is-eq tx-sender (get client task))
                  (is-eq (some tx-sender) (get worker task))) ERR-NOT-AUTHORIZED)
    
    ;; Create milestone
    (map-set task-milestones
      { milestone-id: milestone-id }
      {
        task-id: task-id,
        title: title,
        description: description,
        status: STATUS-OPEN,
        completed-at: none
      }
    )
    
    ;; Update milestone counter
    (var-set milestone-counter milestone-id)
    
    (ok milestone-id)
  )
)

;; Complete a milestone
(define-public (complete-milestone (milestone-id uint))
  (let (
    (milestone (unwrap! (map-get? task-milestones { milestone-id: milestone-id }) ERR-MILESTONE-NOT-FOUND))
    (task (unwrap! (map-get? tasks { task-id: (get task-id milestone) }) ERR-TASK-NOT-FOUND))
  )
    ;; Validate authorization
    (asserts! (is-eq (some tx-sender) (get worker task)) ERR-NOT-AUTHORIZED)
    
    ;; Update milestone
    (map-set task-milestones
      { milestone-id: milestone-id }
      (merge milestone {
        status: STATUS-COMPLETED,
        completed-at: (some stacks-block-height)
      })
    )
    
    (ok true)
  )
)

;; =================================
;; READ-ONLY FUNCTIONS
;; =================================

;; Get task details
(define-read-only (get-task (task-id uint))
  (map-get? tasks { task-id: task-id })
)

;; Get user profile
(define-read-only (get-user-profile (user principal))
  (map-get? user-profiles { user: user })
)

;; Get task review
(define-read-only (get-task-review (task-id uint))
  (map-get? task-reviews { task-id: task-id })
)

;; Get milestone details
(define-read-only (get-milestone (milestone-id uint))
  (map-get? task-milestones { milestone-id: milestone-id })
)

;; Get current task counter
(define-read-only (get-task-counter)
  (var-get task-counter)
)

;; Calculate completion rate for a user
(define-read-only (get-completion-rate (user principal))
  (match (map-get? user-profiles { user: user })
    user-data 
      (let (
        (total (get total-tasks user-data))
        (completed (get completed-tasks user-data))
      )
        (if (> total u0)
          (/ (* completed u100) total)
          u0
        )
      )
    u0
  )
)

;; Get user's reputation score
(define-read-only (get-user-reputation (user principal))
  (match (map-get? user-profiles { user: user })
    user-data (get reputation-score user-data)
    u0
  )
)

;; Check if task exists
(define-read-only (task-exists (task-id uint))
  (is-some (map-get? tasks { task-id: task-id }))
)

;; Get payment escrow status
(define-read-only (get-payment-status (task-id uint))
  (map-get? payment-escrow { task-id: task-id })
)

