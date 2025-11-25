;; Decentralized Academic Merit Awards Platform Smart Contract
;; This contract enables transparent, skill-based scholarship distribution where program
;; administrators create funding opportunities with specific competency requirements,
;; authorized evaluators certify student skills, and eligible applicants receive awards
;; through an immutable, verifiable blockchain system that ensures fair merit-based allocation

;; Error codes for access control and permissions
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-VERIFIER-NOT-PERMITTED (err u112))
(define-constant ERR-INVALID-INPUT-DATA (err u106))

;; Error codes for data retrieval failures
(define-constant ERR-PROGRAM-NOT-FOUND (err u101))
(define-constant ERR-COMPETENCY-NOT-FOUND (err u102))
(define-constant ERR-SUBMISSION-NOT-FOUND (err u105))

;; Error codes for operational constraints
(define-constant ERR-PROGRAM-CLOSED (err u107))
(define-constant ERR-APPLICATION-PERIOD-ENDED (err u110))
(define-constant ERR-AWARD-CAPACITY-REACHED (err u103))

;; Error codes for application processing
(define-constant ERR-DUPLICATE-APPLICATION (err u104))
(define-constant ERR-RECIPIENT-ALREADY-FUNDED (err u108))
(define-constant ERR-COMPETENCY-UNVERIFIED (err u109))
(define-constant ERR-ELIGIBILITY-CRITERIA-FAILED (err u111))

;; Contract administrator with full system access
(define-constant platform-administrator tx-sender)

;; Auto-incrementing identifiers for entity tracking
(define-data-var next-program-identifier uint u1)
(define-data-var next-competency-identifier uint u1)

;; Registry of scholarship funding programs with award criteria
(define-map funding-programs
    { id: uint }
    {
        title: (string-ascii 100),
        description: (string-ascii 500),
        award-value: uint,
        recipient-capacity: uint,
        funded-count: uint,
        deadline-block: uint,
        required-competencies: (list 10 uint),
        minimum-mastery-level: uint,
        is-active: bool,
        creator: principal
    }
)

;; Catalog of verifiable skills and competencies
(define-map competency-catalog
    { id: uint }
    {
        name: (string-ascii 50),
        description: (string-ascii 200),
        validation-criteria: (string-ascii 300),
        is-active: bool,
        creator: principal
    }
)

;; Student skill certifications with proficiency tracking
(define-map student-certifications
    { student: principal, competency-id: uint }
    {
        mastery-level: uint,
        certified-at-block: uint,
        certifier: principal,
        proof-hash: (string-ascii 64)
    }
)

;; Submitted applications for scholarship programs
(define-map student-applications
    { applicant: principal, program-id: uint }
    {
        submitted-at-block: uint,
        status: (string-ascii 20),
        competency-list: (list 10 uint),
        evidence-hashes: (list 10 (string-ascii 64))
    }
)

;; Awarded scholarships and payment tracking
(define-map award-records
    { recipient: principal, program-id: uint }
    {
        awarded-at-block: uint,
        amount: uint,
        payment-finalized: bool,
        transaction-id: (optional (string-ascii 64))
    }
)

;; Authorized evaluators for competency certification
(define-map evaluator-permissions
    { evaluator: principal, competency-id: uint }
    { 
        is-authorized: bool, 
        granted-at-block: uint 
    }
)

;; Fetch complete details of a funding program
(define-read-only (get-program-info (program-id uint))
    (map-get? funding-programs { id: program-id })
)

;; Fetch complete details of a competency definition
(define-read-only (get-competency-info (competency-id uint))
    (map-get? competency-catalog { id: competency-id })
)

;; Fetch certification record for specific student and competency
(define-read-only (get-certification-record (student-address principal) (competency-id uint))
    (map-get? student-certifications { student: student-address, competency-id: competency-id })
)

;; Fetch application submission details
(define-read-only (get-application-record (applicant-address principal) (program-id uint))
    (map-get? student-applications { applicant: applicant-address, program-id: program-id })
)

;; Fetch award distribution details
(define-read-only (get-award-record (recipient-address principal) (program-id uint))
    (map-get? award-records { recipient: recipient-address, program-id: program-id })
)

;; Verify if evaluator is authorized for specific competency
(define-read-only (is-authorized-evaluator (evaluator-address principal) (competency-id uint))
    (default-to false 
        (get is-authorized 
            (map-get? evaluator-permissions 
                { evaluator: evaluator-address, competency-id: competency-id })))
)

;; Get current program ID counter value
(define-read-only (get-program-id-counter)
    (var-get next-program-identifier)
)

;; Get current competency ID counter value
(define-read-only (get-competency-id-counter)
    (var-get next-competency-identifier)
)

;; Check if applicant meets all program requirements
(define-read-only (check-eligibility (applicant-address principal) (program-id uint))
    (match (get-program-info program-id)
        program-details
        (let (
            (needed-competencies (get required-competencies program-details))
            (threshold-level (get minimum-mastery-level program-details))
            (application-deadline (get deadline-block program-details))
            (program-status (get is-active program-details))
        )
        (and 
            program-status
            (> application-deadline block-height)
            (has-required-certifications applicant-address needed-competencies threshold-level)
        ))
        false
    )
)

;; Verify student has all required certifications at minimum level
(define-private (has-required-certifications 
    (student-address principal) 
    (competency-ids (list 10 uint)) 
    (threshold-level uint))
    (fold check-certification-requirement competency-ids true)
)

;; Validate single certification requirement in fold
(define-private (check-certification-requirement (competency-id uint) (meets-requirements bool))
    (and meets-requirements
        (match (get-certification-record tx-sender competency-id)
            cert-data (>= (get mastery-level cert-data) (var-get next-competency-identifier))
            false
        )
    )
)

;; Validate text field length constraints
(define-private (is-valid-description (text (string-ascii 500)))
    (and 
        (> (len text) u0)
        (<= (len text) u500)
    )
)

;; Validate competency list structure
(define-private (is-valid-competency-list (competency-ids (list 10 uint)))
    (and 
        (> (len competency-ids) u0)
        (<= (len competency-ids) u10)
    )
)

;; Validate verification criteria format
(define-private (is-valid-criteria (criteria (string-ascii 300)))
    (and 
        (> (len criteria) u0)
        (<= (len criteria) u300)
    )
)

;; Validate evidence hash list format
(define-private (is-valid-hash-list (hashes (list 10 (string-ascii 64))))
    (and 
        (> (len hashes) u0)
        (<= (len hashes) u10)
    )
)

;; Validate principal is not zero address
(define-private (is-valid-address (address principal))
    (not (is-eq address 'SP000000000000000000002Q6VF78))
)

;; Check if caller has admin privileges
(define-private (is-platform-admin (caller principal))
    (is-eq caller platform-administrator)
)

;; Create new scholarship program with eligibility requirements
(define-public (create-program 
    (program-title (string-ascii 100))
    (program-description (string-ascii 500))
    (award-amount uint)
    (max-recipients uint)
    (application-deadline uint)
    (required-competencies (list 10 uint))
    (mastery-threshold uint)
)
    (let (
        (new-id (var-get next-program-identifier))
    )
    (if (or (is-eq tx-sender platform-administrator) (is-platform-admin tx-sender))
        (begin
            (asserts! (> (len program-title) u0) ERR-INVALID-INPUT-DATA)
            (asserts! (is-valid-description program-description) ERR-INVALID-INPUT-DATA)
            (asserts! (> award-amount u0) ERR-INVALID-INPUT-DATA)
            (asserts! (> max-recipients u0) ERR-INVALID-INPUT-DATA)
            (asserts! (> application-deadline block-height) ERR-INVALID-INPUT-DATA)
            (asserts! (> mastery-threshold u0) ERR-INVALID-INPUT-DATA)
            (asserts! (is-valid-competency-list required-competencies) ERR-INVALID-INPUT-DATA)
            
            (map-set funding-programs
                { id: new-id }
                {
                    title: program-title,
                    description: program-description,
                    award-value: award-amount,
                    recipient-capacity: max-recipients,
                    funded-count: u0,
                    deadline-block: application-deadline,
                    required-competencies: required-competencies,
                    minimum-mastery-level: mastery-threshold,
                    is-active: true,
                    creator: tx-sender
                }
            )
            
            (var-set next-program-identifier (+ new-id u1))
            (ok new-id)
        )
        ERR-UNAUTHORIZED-ACCESS
    ))
)

;; Add new competency to the platform catalog
(define-public (define-competency 
    (competency-name (string-ascii 50))
    (competency-description (string-ascii 200))
    (validation-criteria (string-ascii 300))
)
    (let (
        (new-id (var-get next-competency-identifier))
    )
    (if (or (is-eq tx-sender platform-administrator) (is-platform-admin tx-sender))
        (begin
            (asserts! (> (len competency-name) u0) ERR-INVALID-INPUT-DATA)
            (asserts! (> (len competency-description) u0) ERR-INVALID-INPUT-DATA)
            (asserts! (is-valid-criteria validation-criteria) ERR-INVALID-INPUT-DATA)
            
            (map-set competency-catalog
                { id: new-id }
                {
                    name: competency-name,
                    description: competency-description,
                    validation-criteria: validation-criteria,
                    is-active: true,
                    creator: tx-sender
                }
            )
            
            (var-set next-competency-identifier (+ new-id u1))
            (ok new-id)
        )
        ERR-UNAUTHORIZED-ACCESS
    ))
)

;; Certify student mastery of specific competency
(define-public (certify-student 
    (student-address principal)
    (competency-id uint)
    (mastery-level uint)
    (evidence-hash (string-ascii 64))
)
    (begin
        (asserts! (is-valid-address student-address) ERR-INVALID-INPUT-DATA)
        (asserts! (is-some (get-competency-info competency-id)) ERR-COMPETENCY-NOT-FOUND)
        (asserts! (is-authorized-evaluator tx-sender competency-id) ERR-VERIFIER-NOT-PERMITTED)
        (asserts! (> mastery-level u0) ERR-INVALID-INPUT-DATA)
        (asserts! (> (len evidence-hash) u0) ERR-INVALID-INPUT-DATA)
        
        (map-set student-certifications
            { student: student-address, competency-id: competency-id }
            {
                mastery-level: mastery-level,
                certified-at-block: block-height,
                certifier: tx-sender,
                proof-hash: evidence-hash
            }
        )
        
        (ok true)
    )
)

;; Submit application for scholarship program
(define-public (apply-for-program 
    (program-id uint)
    (competency-ids (list 10 uint))
    (evidence-hashes (list 10 (string-ascii 64)))
)
    (let (
        (program-details (unwrap! (get-program-info program-id) ERR-PROGRAM-NOT-FOUND))
        (existing-submission (get-application-record tx-sender program-id))
    )
    (begin
        (asserts! (is-valid-competency-list competency-ids) ERR-INVALID-INPUT-DATA)
        (asserts! (is-valid-hash-list evidence-hashes) ERR-INVALID-INPUT-DATA)
        (asserts! (get is-active program-details) ERR-PROGRAM-CLOSED)
        (asserts! (> (get deadline-block program-details) block-height) ERR-APPLICATION-PERIOD-ENDED)
        (asserts! (is-none existing-submission) ERR-DUPLICATE-APPLICATION)
        (asserts! (check-eligibility tx-sender program-id) ERR-ELIGIBILITY-CRITERIA-FAILED)
        
        (map-set student-applications
            { applicant: tx-sender, program-id: program-id }
            {
                submitted-at-block: block-height,
                status: "pending",
                competency-list: competency-ids,
                evidence-hashes: evidence-hashes
            }
        )
        
        (ok true)
    ))
)

;; Award scholarship to qualified applicant
(define-public (award-scholarship (recipient-address principal) (program-id uint))
    (let (
        (program-details (unwrap! (get-program-info program-id) ERR-PROGRAM-NOT-FOUND))
        (application-details (unwrap! (get-application-record recipient-address program-id) ERR-SUBMISSION-NOT-FOUND))
        (existing-award (get-award-record recipient-address program-id))
    )
    (begin
        (asserts! (is-valid-address recipient-address) ERR-INVALID-INPUT-DATA)
        (asserts! (or 
            (is-eq tx-sender platform-administrator)
            (is-eq tx-sender (get creator program-details))
        ) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (get is-active program-details) ERR-PROGRAM-CLOSED)
        (asserts! (is-none existing-award) ERR-RECIPIENT-ALREADY-FUNDED)
        (asserts! (< (get funded-count program-details) (get recipient-capacity program-details)) ERR-AWARD-CAPACITY-REACHED)
        (asserts! (check-eligibility recipient-address program-id) ERR-ELIGIBILITY-CRITERIA-FAILED)
        
        (map-set student-applications
            { applicant: recipient-address, program-id: program-id }
            (merge application-details { status: "awarded" })
        )
        
        (map-set award-records
            { recipient: recipient-address, program-id: program-id }
            {
                awarded-at-block: block-height,
                amount: (get award-value program-details),
                payment-finalized: false,
                transaction-id: none
            }
        )
        
        (map-set funding-programs
            { id: program-id }
            (merge program-details { 
                funded-count: (+ (get funded-count program-details) u1)
            })
        )
        
        (ok true)
    ))
)

;; Authorize evaluator for specific competency
(define-public (authorize-evaluator (evaluator-address principal) (competency-id uint))
    (begin
        (asserts! (is-eq tx-sender platform-administrator) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-address evaluator-address) ERR-INVALID-INPUT-DATA)
        (asserts! (is-some (get-competency-info competency-id)) ERR-COMPETENCY-NOT-FOUND)
        
        (map-set evaluator-permissions
            { evaluator: evaluator-address, competency-id: competency-id }
            { is-authorized: true, granted-at-block: block-height }
        )
        
        (ok true)
    )
)

;; Deactivate program to prevent new applications
(define-public (close-program (program-id uint))
    (let (
        (program-details (unwrap! (get-program-info program-id) ERR-PROGRAM-NOT-FOUND))
    )
    (begin
        (asserts! (or 
            (is-eq tx-sender platform-administrator)
            (is-eq tx-sender (get creator program-details))
        ) ERR-UNAUTHORIZED-ACCESS)
        
        (map-set funding-programs
            { id: program-id }
            (merge program-details { is-active: false })
        )
        
        (ok true)
    ))
)

;; Record payment completion with transaction reference
(define-public (finalize-payment 
    (recipient-address principal) 
    (program-id uint) 
    (transaction-reference (string-ascii 64))
)
    (let (
        (award-details (unwrap! (get-award-record recipient-address program-id) ERR-SUBMISSION-NOT-FOUND))
        (program-details (unwrap! (get-program-info program-id) ERR-PROGRAM-NOT-FOUND))
    )
    (begin
        (asserts! (is-valid-address recipient-address) ERR-INVALID-INPUT-DATA)
        (asserts! (or 
            (is-eq tx-sender platform-administrator)
            (is-eq tx-sender (get creator program-details))
        ) ERR-UNAUTHORIZED-ACCESS)
        
        (map-set award-records
            { recipient: recipient-address, program-id: program-id }
            (merge award-details { 
                payment-finalized: true,
                transaction-id: (some transaction-reference)
            })
        )
        
        (ok true)
    ))
)