;; Emergency Response Hub Contract
;; Manages emergency volunteer coordination, resource allocation, and rapid response capabilities

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-not-certified (err u105))
(define-constant err-resource-unavailable (err u106))

;; Data Variables
(define-data-var incident-nonce uint u0)
(define-data-var resource-nonce uint u0)
(define-data-var training-nonce uint u0)
(define-data-var total-responses uint u0)
(define-data-var total-volunteers uint u0)

;; Certification Types: 1=first-aid, 2=cpr, 3=emt, 4=search-rescue, 5=disaster-response
;; Incident Status: 1=reported, 2=responding, 3=resolved, 4=closed
;; Incident Severity: 1=low, 2=medium, 3=high, 4=critical
;; Resource Types: 1=aed, 2=first-aid-kit, 3=emergency-supplies, 4=communication, 5=transport

;; Data Maps

;; Emergency response volunteers
(define-map emergency-volunteers
    principal
    {
        name: (string-ascii 100),
        certifications: (list 10 uint),
        location: (string-ascii 100),
        response-radius-km: uint,
        available: bool,
        total-responses: uint,
        certification-expiry: uint
    }
)

;; Emergency incidents
(define-map emergency-incidents
    uint
    {
        reporter: principal,
        incident-type: (string-ascii 100),
        severity: uint,
        location: (string-ascii 200),
        description: (string-ascii 300),
        status: uint,
        reported-at: uint,
        resolved-at: uint,
        responders: (list 5 principal)
    }
)

;; Emergency resources
(define-map emergency-resources
    uint
    {
        resource-type: uint,
        name: (string-ascii 100),
        location: (string-ascii 100),
        owner: principal,
        available: bool,
        last-maintenance: uint,
        expiration: uint
    }
)

;; Resource deployments
(define-map resource-deployments
    { incident-id: uint, resource-id: uint }
    {
        deployed-by: principal,
        deployed-at: uint,
        returned-at: uint
    }
)

;; Training programs
(define-map training-programs
    uint
    {
        program-name: (string-ascii 100),
        certification-type: uint,
        instructor: principal,
        scheduled-date: uint,
        capacity: uint,
        enrolled-count: uint,
        duration-hours: uint
    }
)

;; Training enrollments
(define-map training-enrollments
    { program-id: uint, participant: principal }
    {
        enrolled-at: uint,
        completed: bool,
        completion-date: uint,
        score: uint
    }
)

;; Volunteer response records
(define-map response-records
    { incident-id: uint, volunteer: principal }
    {
        responded-at: uint,
        actions-taken: (string-ascii 200),
        outcome: (string-ascii 200)
    }
)

;; Community resilience metrics
(define-map resilience-metrics
    (string-ascii 50)
    {
        metric-value: uint,
        last-updated: uint
    }
)

;; Read-only functions

(define-read-only (get-volunteer (volunteer principal))
    (map-get? emergency-volunteers volunteer)
)

(define-read-only (get-incident (incident-id uint))
    (map-get? emergency-incidents incident-id)
)

(define-read-only (get-resource (resource-id uint))
    (map-get? emergency-resources resource-id)
)

(define-read-only (get-training-program (program-id uint))
    (map-get? training-programs program-id)
)

(define-read-only (get-training-enrollment (program-id uint) (participant principal))
    (map-get? training-enrollments { program-id: program-id, participant: participant })
)

(define-read-only (get-response-record (incident-id uint) (volunteer principal))
    (map-get? response-records { incident-id: incident-id, volunteer: volunteer })
)

(define-read-only (get-total-responses)
    (ok (var-get total-responses))
)

(define-read-only (get-total-volunteers)
    (ok (var-get total-volunteers))
)

(define-read-only (is-volunteer-certified (volunteer principal) (cert-type uint))
    (match (map-get? emergency-volunteers volunteer)
        vol (ok (and
            (is-some (index-of (get certifications vol) cert-type))
            (> (get certification-expiry vol) stacks-block-height)
        ))
        (err err-not-found)
    )
)

;; Public functions

;; Register emergency volunteer
(define-public (register-volunteer
    (name (string-ascii 100))
    (certifications (list 10 uint))
    (location (string-ascii 100))
    (response-radius-km uint)
    (certification-expiry uint)
)
    (begin
        (asserts! (is-none (map-get? emergency-volunteers tx-sender)) err-already-exists)
        
        (map-set emergency-volunteers tx-sender {
            name: name,
            certifications: certifications,
            location: location,
            response-radius-km: response-radius-km,
            available: true,
            total-responses: u0,
            certification-expiry: certification-expiry
        })
        
        (var-set total-volunteers (+ (var-get total-volunteers) u1))
        (ok true)
    )
)

;; Update volunteer availability
(define-public (update-availability (available bool))
    (let
        (
            (volunteer (unwrap! (map-get? emergency-volunteers tx-sender) err-not-found))
        )
        (ok (map-set emergency-volunteers tx-sender (merge volunteer { available: available })))
    )
)

;; Report emergency incident
(define-public (report-incident
    (incident-type (string-ascii 100))
    (severity uint)
    (location (string-ascii 200))
    (description (string-ascii 300))
)
    (let
        (
            (incident-id (+ (var-get incident-nonce) u1))
        )
        (map-set emergency-incidents incident-id {
            reporter: tx-sender,
            incident-type: incident-type,
            severity: severity,
            location: location,
            description: description,
            status: u1,
            reported-at: stacks-block-height,
            resolved-at: u0,
            responders: (list)
        })
        
        (var-set incident-nonce incident-id)
        (ok incident-id)
    )
)

;; Volunteer responds to incident
(define-public (respond-to-incident (incident-id uint))
    (let
        (
            (incident (unwrap! (map-get? emergency-incidents incident-id) err-not-found))
            (volunteer (unwrap! (map-get? emergency-volunteers tx-sender) err-not-found))
        )
        (asserts! (get available volunteer) err-unauthorized)
        (asserts! (is-eq (get status incident) u1) err-invalid-status)
        (asserts! (> (get certification-expiry volunteer) stacks-block-height) err-not-certified)
        
        ;; Add responder to incident
        (map-set emergency-incidents incident-id (merge incident {
            status: u2,
            responders: (unwrap-panic (as-max-len? (append (get responders incident) tx-sender) u5))
        }))
        
        ;; Update volunteer stats
        (map-set emergency-volunteers tx-sender (merge volunteer {
            total-responses: (+ (get total-responses volunteer) u1)
        }))
        
        (var-set total-responses (+ (var-get total-responses) u1))
        (ok true)
    )
)

;; Record response actions
(define-public (record-response-actions
    (incident-id uint)
    (actions-taken (string-ascii 200))
    (outcome (string-ascii 200))
)
    (let
        (
            (incident (unwrap! (map-get? emergency-incidents incident-id) err-not-found))
        )
        (asserts! (is-some (index-of (get responders incident) tx-sender)) err-unauthorized)
        
        (ok (map-set response-records { incident-id: incident-id, volunteer: tx-sender } {
            responded-at: stacks-block-height,
            actions-taken: actions-taken,
            outcome: outcome
        }))
    )
)

;; Resolve incident
(define-public (resolve-incident (incident-id uint))
    (let
        (
            (incident (unwrap! (map-get? emergency-incidents incident-id) err-not-found))
        )
        (asserts! (or
            (is-eq tx-sender (get reporter incident))
            (is-some (index-of (get responders incident) tx-sender))
        ) err-unauthorized)
        (asserts! (is-eq (get status incident) u2) err-invalid-status)
        
        (ok (map-set emergency-incidents incident-id (merge incident {
            status: u3,
            resolved-at: stacks-block-height
        })))
    )
)

;; Register emergency resource
(define-public (register-resource
    (resource-type uint)
    (name (string-ascii 100))
    (location (string-ascii 100))
    (expiration uint)
)
    (let
        (
            (resource-id (+ (var-get resource-nonce) u1))
        )
        (map-set emergency-resources resource-id {
            resource-type: resource-type,
            name: name,
            location: location,
            owner: tx-sender,
            available: true,
            last-maintenance: stacks-block-height,
            expiration: expiration
        })
        
        (var-set resource-nonce resource-id)
        (ok resource-id)
    )
)

;; Deploy resource to incident
(define-public (deploy-resource (incident-id uint) (resource-id uint))
    (let
        (
            (incident (unwrap! (map-get? emergency-incidents incident-id) err-not-found))
            (resource (unwrap! (map-get? emergency-resources resource-id) err-not-found))
        )
        (asserts! (get available resource) err-resource-unavailable)
        (asserts! (or
            (is-eq tx-sender (get owner resource))
            (is-some (index-of (get responders incident) tx-sender))
        ) err-unauthorized)
        
        ;; Mark resource as unavailable
        (map-set emergency-resources resource-id (merge resource { available: false }))
        
        ;; Record deployment
        (map-set resource-deployments { incident-id: incident-id, resource-id: resource-id } {
            deployed-by: tx-sender,
            deployed-at: stacks-block-height,
            returned-at: u0
        })
        
        (ok true)
    )
)

;; Return deployed resource
(define-public (return-resource (incident-id uint) (resource-id uint))
    (let
        (
            (deployment (unwrap! (map-get? resource-deployments { incident-id: incident-id, resource-id: resource-id }) err-not-found))
            (resource (unwrap! (map-get? emergency-resources resource-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get owner resource)) err-unauthorized)
        
        ;; Mark resource as available
        (map-set emergency-resources resource-id (merge resource { available: true }))
        
        ;; Update deployment
        (map-set resource-deployments { incident-id: incident-id, resource-id: resource-id } (merge deployment {
            returned-at: stacks-block-height
        }))
        
        (ok true)
    )
)

;; Create training program
(define-public (create-training-program
    (program-name (string-ascii 100))
    (certification-type uint)
    (scheduled-date uint)
    (capacity uint)
    (duration-hours uint)
)
    (let
        (
            (program-id (+ (var-get training-nonce) u1))
            (volunteer (unwrap! (map-get? emergency-volunteers tx-sender) err-unauthorized))
        )
        (map-set training-programs program-id {
            program-name: program-name,
            certification-type: certification-type,
            instructor: tx-sender,
            scheduled-date: scheduled-date,
            capacity: capacity,
            enrolled-count: u0,
            duration-hours: duration-hours
        })
        
        (var-set training-nonce program-id)
        (ok program-id)
    )
)

;; Enroll in training
(define-public (enroll-in-training (program-id uint))
    (let
        (
            (program (unwrap! (map-get? training-programs program-id) err-not-found))
        )
        (asserts! (< (get enrolled-count program) (get capacity program)) (err u107))
        (asserts! (is-none (map-get? training-enrollments { program-id: program-id, participant: tx-sender })) err-already-exists)
        
        (map-set training-enrollments { program-id: program-id, participant: tx-sender } {
            enrolled-at: stacks-block-height,
            completed: false,
            completion-date: u0,
            score: u0
        })
        
        (map-set training-programs program-id (merge program {
            enrolled-count: (+ (get enrolled-count program) u1)
        }))
        
        (ok true)
    )
)

;; Complete training and issue certification
(define-public (complete-training (program-id uint) (participant principal) (score uint))
    (let
        (
            (program (unwrap! (map-get? training-programs program-id) err-not-found))
            (enrollment (unwrap! (map-get? training-enrollments { program-id: program-id, participant: participant }) err-not-found))
            (volunteer (unwrap! (map-get? emergency-volunteers participant) err-not-found))
        )
        (asserts! (is-eq tx-sender (get instructor program)) err-unauthorized)
        
        ;; Update enrollment
        (map-set training-enrollments { program-id: program-id, participant: participant } (merge enrollment {
            completed: true,
            completion-date: stacks-block-height,
            score: score
        }))
        
        ;; Update volunteer certifications if passing score
        (if (>= score u70)
            (map-set emergency-volunteers participant (merge volunteer {
                certifications: (unwrap-panic (as-max-len? 
                    (append (get certifications volunteer) (get certification-type program)) 
                    u10
                )),
                certification-expiry: (+ stacks-block-height u52560)
            }))
            true
        )
        
        (ok true)
    )
)

;; Close incident
(define-public (close-incident (incident-id uint))
    (let
        (
            (incident (unwrap! (map-get? emergency-incidents incident-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get reporter incident)) err-unauthorized)
        (asserts! (is-eq (get status incident) u3) err-invalid-status)
        
        (ok (map-set emergency-incidents incident-id (merge incident { status: u4 })))
    )
)

