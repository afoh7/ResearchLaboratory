;; ResearchLaboratory - Multi-Study Scientific Management Contract
;; A comprehensive Clarity smart contract for managing research studies with scientist governance
;; Built for Stacks blockchain

;; ==================== CONSTANTS ====================

(define-constant lab-director tx-sender)
(define-constant err-director-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-insufficient-funding (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-invalid-stage (err u106))
(define-constant err-study-not-active (err u107))
(define-constant err-experiment-completed (err u108))
(define-constant err-insufficient-peer-reviews (err u109))
(define-constant err-lab-suspended (err u110))

(define-constant min-peer-review-percentage u60)
(define-constant publication-points u10)
(define-constant max-hypothesis-length u256)

;; Study status constants
(define-constant stage-proposal u0)
(define-constant stage-data-collection u1)
(define-constant stage-analysis u2)
(define-constant stage-published u3)
(define-constant stage-rejected u4)

;; ==================== DATA VARIABLES ====================

(define-data-var lab-suspended bool false)
(define-data-var current-study-id uint u1)
(define-data-var total-studies uint u0)
(define-data-var total-experiments uint u0)
(define-data-var total-grants uint u0)
(define-data-var available-grants uint u0)

;; ==================== DATA MAPS ====================

;; Study data structure
(define-map studies 
  { study-id: uint }
  {
    research-title: (string-ascii 64),
    hypothesis: (string-ascii 256),
    grant-amount: uint,
    deadline: uint,
    stage: uint,
    principal-investigator: principal,
    completed-experiments: uint,
    total-experiments: uint,
    peer-reviews: uint,
    required-reviews: uint,
    submitted-at: uint
  }
)

;; Experiment data structure
(define-map experiments
  { experiment-id: uint }
  {
    study-id: uint,
    methodology: (string-ascii 256),
    researcher: principal,
    stipend: uint,
    completed: bool,
    concluded-at: uint,
    initiated-at: uint
  }
)

;; Scientist data structure
(define-map scientists
  { scientist: principal }
  {
    specialization: (string-ascii 32),
    joined-at: uint,
    is-active: bool,
    h-index: uint
  }
)

;; Study peer reviews
(define-map study-peer-reviews
  { study-id: uint, peer: principal }
  { reviewed: bool }
)

;; Scientist stipends
(define-map stipends
  { scientist: principal }
  { amount: uint }
)

;; Scientist list for iteration
(define-data-var scientist-count uint u0)
(define-map scientist-registry
  { index: uint }
  { scientist: principal }
)

;; ==================== PRIVATE FUNCTIONS ====================

(define-private (is-lab-director)
  (is-eq tx-sender lab-director)
)

(define-private (is-scientist (user principal))
  (match (map-get? scientists { scientist: user })
    scientist-data (get is-active scientist-data)
    false
  )
)

(define-private (is-principal-investigator (study-id uint) (user principal))
  (match (map-get? studies { study-id: study-id })
    study-data (is-eq (get principal-investigator study-data) user)
    false
  )
)

(define-private (is-valid-stage-transition (old-stage uint) (new-stage uint))
  (or
    ;; Proposal -> Data Collection
    (and (is-eq old-stage stage-proposal) (is-eq new-stage stage-data-collection))
    ;; Data Collection -> Analysis
    (and (is-eq old-stage stage-data-collection) (is-eq new-stage stage-analysis))
    ;; Analysis -> Published
    (and (is-eq old-stage stage-analysis) (is-eq new-stage stage-published))
    ;; Any stage -> Rejected (by director only)
    (and (is-lab-director) (is-eq new-stage stage-rejected))
  )
)

(define-private (increment-scientist-count)
  (let ((current-count (var-get scientist-count)))
    (var-set scientist-count (+ current-count u1))
    current-count
  )
)

;; ==================== READ-ONLY FUNCTIONS ====================

(define-read-only (get-study (study-id uint))
  (map-get? studies { study-id: study-id })
)

(define-read-only (get-experiment (experiment-id uint))
  (map-get? experiments { experiment-id: experiment-id })
)

(define-read-only (get-scientist (scientist principal))
  (map-get? scientists { scientist: scientist })
)

(define-read-only (get-stipend-balance (scientist principal))
  (default-to u0 (get amount (map-get? stipends { scientist: scientist })))
)

(define-read-only (get-study-peer-review (study-id uint) (peer principal))
  (default-to false (get reviewed (map-get? study-peer-reviews { study-id: study-id, peer: peer })))
)

(define-read-only (get-laboratory-info)
  {
    director: lab-director,
    suspended: (var-get lab-suspended),
    current-study-id: (var-get current-study-id),
    total-studies: (var-get total-studies),
    total-experiments: (var-get total-experiments),
    total-grants: (var-get total-grants),
    available-grants: (var-get available-grants),
    scientist-count: (var-get scientist-count)
  }
)

(define-read-only (is-lab-suspended)
  (var-get lab-suspended)
)

;; ==================== ADMIN FUNCTIONS ====================

(define-public (suspend-lab)
  (begin
    (asserts! (is-lab-director) err-director-only)
    (var-set lab-suspended true)
    (ok true)
  )
)

(define-public (resume-lab)
  (begin
    (asserts! (is-lab-director) err-director-only)
    (var-set lab-suspended false)
    (ok true)
  )
)

(define-public (onboard-scientist (scientist principal) (specialization (string-ascii 32)))
  (begin
    (asserts! (is-lab-director) err-director-only)
    (asserts! (not (is-lab-suspended)) err-lab-suspended)
    (asserts! (> (len specialization) u0) err-invalid-input)
    (asserts! (not (is-scientist scientist)) err-already-exists)
    
    (let ((index (increment-scientist-count)))
      (map-set scientists
        { scientist: scientist }
        {
          specialization: specialization,
          joined-at: block-height,
          is-active: true,
          h-index: u0
        }
      )
      (map-set scientist-registry
        { index: index }
        { scientist: scientist }
      )
      (ok true)
    )
  )
)

(define-public (retire-scientist (scientist principal))
  (begin
    (asserts! (is-lab-director) err-director-only)
    (asserts! (not (is-lab-suspended)) err-lab-suspended)
    (asserts! (is-scientist scientist) err-not-found)
    (asserts! (not (is-eq scientist lab-director)) err-unauthorized)
    
    (match (map-get? scientists { scientist: scientist })
      scientist-data
      (begin
        (map-set scientists
          { scientist: scientist }
          (merge scientist-data { is-active: false })
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; ==================== STUDY MANAGEMENT ====================

(define-public (submit-study 
  (research-title (string-ascii 64))
  (hypothesis (string-ascii 256))
  (grant-amount uint)
  (deadline uint)
  (principal-investigator principal)
  (required-reviews uint)
)
  (begin
    (asserts! (is-lab-director) err-director-only)
    (asserts! (not (is-lab-suspended)) err-lab-suspended)
    (asserts! (> (len research-title) u0) err-invalid-input)
    (asserts! (> grant-amount u0) err-invalid-input)
    (asserts! (> deadline block-height) err-invalid-input)
    (asserts! (> required-reviews u0) err-invalid-input)
    (asserts! (>= (var-get available-grants) grant-amount) err-insufficient-funding)
    
    (let (
      (new-study-id (+ (var-get total-studies) u1))
    )
      (map-set studies
        { study-id: new-study-id }
        {
          research-title: research-title,
          hypothesis: hypothesis,
          grant-amount: grant-amount,
          deadline: deadline,
          stage: stage-proposal,
          principal-investigator: principal-investigator,
          completed-experiments: u0,
          total-experiments: u0,
          peer-reviews: u0,
          required-reviews: required-reviews,
          submitted-at: block-height
        }
      )
      
      (var-set total-studies new-study-id)
      (var-set total-grants (+ (var-get total-grants) grant-amount))
      (var-set available-grants (- (var-get available-grants) grant-amount))
      
      (ok new-study-id)
    )
  )
)

(define-public (advance-study-stage (study-id uint) (new-stage uint))
  (begin
    (asserts! (not (is-lab-suspended)) err-lab-suspended)
    (asserts! (<= new-stage stage-rejected) err-invalid-input)
    
    (match (map-get? studies { study-id: study-id })
      study-data
      (begin
        (asserts! (is-principal-investigator study-id tx-sender) err-unauthorized)
        (asserts! (not (is-eq (get stage study-data) new-stage)) err-invalid-input)
        (asserts! (is-valid-stage-transition (get stage study-data) new-stage) err-invalid-stage)
        
        ;; Check peer reviews for publication
        (if (is-eq new-stage stage-published)
          (asserts! (>= (get peer-reviews study-data) (get required-reviews study-data)) err-insufficient-peer-reviews)
          true
        )
        
        (map-set studies
          { study-id: study-id }
          (merge study-data { stage: new-stage })
        )
        
        ;; Set as current study if collecting data
        (if (is-eq new-stage stage-data-collection)
          (var-set current-study-id study-id)
          true
        )
        
        (ok true)
      )
      err-not-found
    )
  )
)

(define-public (peer-review-study (study-id uint))
  (begin
    (asserts! (not (is-lab-suspended)) err-lab-suspended)
    (asserts! (is-scientist tx-sender) err-unauthorized)
    (asserts! (not (get-study-peer-review study-id tx-sender)) err-already-exists)
    
    (match (map-get? studies { study-id: study-id })
      study-data
      (begin
        (asserts! (is-eq (get stage study-data) stage-analysis) err-invalid-stage)
        
        (map-set study-peer-reviews
          { study-id: study-id, peer: tx-sender }
          { reviewed: true }
        )
        
        (map-set studies
          { study-id: study-id }
          (merge study-data { 
            peer-reviews: (+ (get peer-reviews study-data) u1)
          })
        )
        
        ;; Reward h-index
        (match (map-get? scientists { scientist: tx-sender })
          scientist-data
          (map-set scientists
            { scientist: tx-sender }
            (merge scientist-data { 
              h-index: (+ (get h-index scientist-data) publication-points)
            })
          )
          false
        )
        
        (ok true)
      )
      err-not-found
    )
  )
)

;; ==================== EXPERIMENT MANAGEMENT ====================

(define-public (design-experiment
  (study-id uint)
  (methodology (string-ascii 256))
  (researcher principal)
  (stipend uint)
)
  (begin
    (asserts! (not (is-lab-suspended)) err-lab-suspended)
    (asserts! (> (len methodology) u0) err-invalid-input)
    (asserts! (> stipend u0) err-invalid-input)
    
    (match (map-get? studies { study-id: study-id })
      study-data
      (begin
        (asserts! (is-principal-investigator study-id tx-sender) err-unauthorized)
        (asserts! (is-eq (get stage study-data) stage-data-collection) err-study-not-active)
        
        (let (
          (new-experiment-id (+ (var-get total-experiments) u1))
        )
          (map-set experiments
            { experiment-id: new-experiment-id }
            {
              study-id: study-id,
              methodology: methodology,
              researcher: researcher,
              stipend: stipend,
              completed: false,
              concluded-at: u0,
              initiated-at: block-height
            }
          )
          
          (map-set studies
            { study-id: study-id }
            (merge study-data { 
              total-experiments: (+ (get total-experiments study-data) u1)
            })
          )
          
          (var-set total-experiments new-experiment-id)
          (ok new-experiment-id)
        )
      )
      err-not-found
    )
  )
)

(define-public (conclude-experiment (experiment-id uint))
  (begin
    (asserts! (not (is-lab-suspended)) err-lab-suspended)
    
    (match (map-get? experiments { experiment-id: experiment-id })
      experiment-data
      (begin
        (asserts! (is-eq (get researcher experiment-data) tx-sender) err-unauthorized)
        (asserts! (not (get completed experiment-data)) err-experiment-completed)
        
        (match (map-get? studies { study-id: (get study-id experiment-data) })
          study-data
          (begin
            (asserts! (is-eq (get stage study-data) stage-data-collection) err-study-not-active)
            
            ;; Mark experiment as completed
            (map-set experiments
              { experiment-id: experiment-id }
              (merge experiment-data { 
                completed: true,
                concluded-at: block-height
              })
            )
            
            ;; Update study completed experiments count
            (map-set studies
              { study-id: (get study-id experiment-data) }
              (merge study-data { 
                completed-experiments: (+ (get completed-experiments study-data) u1)
              })
            )
            
            ;; Add stipend to researcher balance
            (let (
              (current-stipend (get-stipend-balance tx-sender))
              (new-stipend (+ current-stipend (get stipend experiment-data)))
            )
              (map-set stipends
                { scientist: tx-sender }
                { amount: new-stipend }
              )
            )
            
            ;; Reward h-index
            (match (map-get? scientists { scientist: tx-sender })
              scientist-data
              (map-set scientists
                { scientist: tx-sender }
                (merge scientist-data { 
                  h-index: (+ (get h-index scientist-data) publication-points)
                })
              )
              false
            )
            
            (ok true)
          )
          err-not-found
        )
      )
      err-not-found
    )
  )
)

;; ==================== FINANCIAL FUNCTIONS ====================

(define-public (allocate-grants (amount uint))
  (begin
    (asserts! (not (is-lab-suspended)) err-lab-suspended)
    (asserts! (> amount u0) err-invalid-input)
    
    ;; Transfer STX to contract
    (match (stx-transfer? amount tx-sender (as-contract tx-sender))
      success
      (begin
        (var-set available-grants (+ (var-get available-grants) amount))
        (ok true)
      )
      error (err error)
    )
  )
)

(define-public (withdraw-stipend)
  (begin
    (asserts! (not (is-lab-suspended)) err-lab-suspended)
    
    (let (
      (scientist-stipend (get-stipend-balance tx-sender))
    )
      (asserts! (> scientist-stipend u0) err-insufficient-funding)
      
      ;; Reset scientist stipend
      (map-set stipends
        { scientist: tx-sender }
        { amount: u0 }
      )
      
      ;; Transfer STX to scientist
      (match (as-contract (stx-transfer? scientist-stipend tx-sender tx-sender))
        success (ok true)
        error (err error)
      )
    )
  )
)

(define-public (emergency-defund)
  (begin
    (asserts! (is-lab-director) err-director-only)
    
    (let (
      (lab-treasury (stx-get-balance (as-contract tx-sender)))
    )
      (asserts! (> lab-treasury u0) err-insufficient-funding)
      
      (match (as-contract (stx-transfer? lab-treasury tx-sender lab-director))
        success (ok true)
        error (err error)
      )
    )
  )
)

;; ==================== INITIALIZATION ====================

;; Initialize lab director as first scientist
(map-set scientists
  { scientist: lab-director }
  {
    specialization: "Director",
    joined-at: block-height,
    is-active: true,
    h-index: u0
  }
)

(map-set scientist-registry
  { index: u0 }
  { scientist: lab-director }
)

(var-set scientist-count u1)