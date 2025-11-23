;; title: AuditorScore
;; version: 1.0.0
;; summary: Security auditor reputation contract
;; description: Tracks audit completion rates, vulnerability findings accuracy,
;;              and client feedback with multi-sig credibility verification

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-value (err u104))
(define-constant err-insufficient-signatures (err u105))
(define-constant err-already-signed (err u106))
(define-constant err-invalid-rating (err u107))

;; Minimum signatures required for credibility verification
(define-constant min-signatures u3)

;; data vars
(define-data-var next-audit-id uint u1)
(define-data-var next-verification-id uint u1)

;; data maps

;; Auditor profile tracking reputation metrics
(define-map auditors
    principal
    {
        total-audits: uint,
        completed-audits: uint,
        total-vulnerabilities-found: uint,
        accurate-findings: uint,
        total-feedback-score: uint,
        feedback-count: uint,
        reputation-score: uint,
        is-verified: bool
    }
)

;; Individual audit records
(define-map audits
    uint ;; audit-id
    {
        auditor: principal,
        client: principal,
        project-name: (string-ascii 100),
        completion-status: (string-ascii 20),
        vulnerabilities-found: uint,
        audit-timestamp: uint,
        is-completed: bool
    }
)

;; Vulnerability findings with accuracy tracking
(define-map vulnerability-findings
    {audit-id: uint, finding-id: uint}
    {
        severity: (string-ascii 20),
        description: (string-ascii 500),
        is-accurate: bool,
        verified-by: (optional principal)
    }
)

;; Client feedback for auditors
(define-map client-feedback
    {audit-id: uint}
    {
        rating: uint, ;; 1-5 stars
        comment: (string-ascii 500),
        timestamp: uint,
        feedback-by: principal
    }
)

;; Multi-sig credibility verification requests
(define-map verification-requests
    uint ;; verification-id
    {
        auditor: principal,
        requester: principal,
        signatures: (list 10 principal),
        signature-count: uint,
        is-approved: bool,
        timestamp: uint
    }
)

;; Track verifiers (trusted entities who can sign verification requests)
(define-map verifiers
    principal
    bool
)

;; Track auditor's verification requests
(define-map auditor-verification
    principal
    uint ;; verification-id
)

;; public functions

;; Register a new auditor
(define-public (register-auditor)
    (let
        (
            (auditor tx-sender)
        )
        (asserts! (is-none (map-get? auditors auditor)) err-already-exists)
        (ok (map-set auditors auditor {
            total-audits: u0,
            completed-audits: u0,
            total-vulnerabilities-found: u0,
            accurate-findings: u0,
            total-feedback-score: u0,
            feedback-count: u0,
            reputation-score: u0,
            is-verified: false
        }))
    )
)

;; Create a new audit
(define-public (create-audit (client principal) (project-name (string-ascii 100)))
    (let
        (
            (auditor tx-sender)
            (audit-id (var-get next-audit-id))
            (auditor-data (unwrap! (map-get? auditors auditor) err-not-found))
        )
        (map-set audits audit-id {
            auditor: auditor,
            client: client,
            project-name: project-name,
            completion-status: "in-progress",
            vulnerabilities-found: u0,
            audit-timestamp: stacks-block-height,
            is-completed: false
        })
        (map-set auditors auditor (merge auditor-data {
            total-audits: (+ (get total-audits auditor-data) u1)
        }))
        (var-set next-audit-id (+ audit-id u1))
        (ok audit-id)
    )
)

;; Complete an audit
(define-public (complete-audit (audit-id uint) (vuln-count uint))
    (let
        (
            (audit (unwrap! (map-get? audits audit-id) err-not-found))
            (auditor (get auditor audit))
            (auditor-data (unwrap! (map-get? auditors auditor) err-not-found))
        )
        (asserts! (is-eq tx-sender auditor) err-unauthorized)
        (asserts! (not (get is-completed audit)) err-invalid-value)

        (map-set audits audit-id (merge audit {
            completion-status: "completed",
            vulnerabilities-found: vuln-count,
            is-completed: true
        }))
        (map-set auditors auditor (merge auditor-data {
            completed-audits: (+ (get completed-audits auditor-data) u1),
            total-vulnerabilities-found: (+ (get total-vulnerabilities-found auditor-data) vuln-count)
        }))
        (try! (update-reputation-score auditor))
        (ok true)
    )
)

;; Add vulnerability finding to an audit
(define-public (add-vulnerability-finding
    (audit-id uint)
    (finding-id uint)
    (severity (string-ascii 20))
    (description (string-ascii 500)))
    (let
        (
            (audit (unwrap! (map-get? audits audit-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get auditor audit)) err-unauthorized)
        (ok (map-set vulnerability-findings
            {audit-id: audit-id, finding-id: finding-id}
            {
                severity: severity,
                description: description,
                is-accurate: false,
                verified-by: none
            }
        ))
    )
)

;; Verify accuracy of a vulnerability finding
(define-public (verify-finding-accuracy
    (audit-id uint)
    (finding-id uint)
    (is-accurate bool))
    (let
        (
            (audit (unwrap! (map-get? audits audit-id) err-not-found))
            (finding (unwrap! (map-get? vulnerability-findings {audit-id: audit-id, finding-id: finding-id}) err-not-found))
            (auditor (get auditor audit))
            (auditor-data (unwrap! (map-get? auditors auditor) err-not-found))
        )
        (asserts! (is-eq tx-sender (get client audit)) err-unauthorized)

        (map-set vulnerability-findings
            {audit-id: audit-id, finding-id: finding-id}
            (merge finding {
                is-accurate: is-accurate,
                verified-by: (some tx-sender)
            })
        )

        (if is-accurate
            (map-set auditors auditor (merge auditor-data {
                accurate-findings: (+ (get accurate-findings auditor-data) u1)
            }))
            true
        )
        (try! (update-reputation-score auditor))
        (ok true)
    )
)

;; Submit client feedback
(define-public (submit-feedback
    (audit-id uint)
    (rating uint)
    (comment (string-ascii 500)))
    (let
        (
            (audit (unwrap! (map-get? audits audit-id) err-not-found))
            (auditor (get auditor audit))
            (auditor-data (unwrap! (map-get? auditors auditor) err-not-found))
        )
        (asserts! (is-eq tx-sender (get client audit)) err-unauthorized)
        (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
        (asserts! (get is-completed audit) err-invalid-value)

        (map-set client-feedback {audit-id: audit-id} {
            rating: rating,
            comment: comment,
            timestamp: stacks-block-height,
            feedback-by: tx-sender
        })

        (map-set auditors auditor (merge auditor-data {
            total-feedback-score: (+ (get total-feedback-score auditor-data) rating),
            feedback-count: (+ (get feedback-count auditor-data) u1)
        }))
        (try! (update-reputation-score auditor))
        (ok true)
    )
)

;; Add a trusted verifier (owner only)
(define-public (add-verifier (verifier principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set verifiers verifier true))
    )
)

;; Remove a verifier (owner only)
(define-public (remove-verifier (verifier principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-delete verifiers verifier))
    )
)

;; Request credibility verification
(define-public (request-verification)
    (let
        (
            (auditor tx-sender)
            (verification-id (var-get next-verification-id))
            (auditor-data (unwrap! (map-get? auditors auditor) err-not-found))
        )
        (asserts! (is-none (map-get? auditor-verification auditor)) err-already-exists)

        (map-set verification-requests verification-id {
            auditor: auditor,
            requester: tx-sender,
            signatures: (list),
            signature-count: u0,
            is-approved: false,
            timestamp: stacks-block-height
        })
        (map-set auditor-verification auditor verification-id)
        (var-set next-verification-id (+ verification-id u1))
        (ok verification-id)
    )
)

;; Sign a verification request (verifiers only)
(define-public (sign-verification (verification-id uint))
    (let
        (
            (verifier tx-sender)
            (request (unwrap! (map-get? verification-requests verification-id) err-not-found))
            (current-signatures (get signatures request))
        )
        (asserts! (default-to false (map-get? verifiers verifier)) err-unauthorized)
        (asserts! (is-none (index-of current-signatures verifier)) err-already-signed)

        (let
            (
                (new-signatures (unwrap! (as-max-len? (append current-signatures verifier) u10) err-invalid-value))
                (new-count (+ (get signature-count request) u1))
                (is-approved (>= new-count min-signatures))
            )
            (map-set verification-requests verification-id (merge request {
                signatures: new-signatures,
                signature-count: new-count,
                is-approved: is-approved
            }))

            (if is-approved
                (let
                    (
                        (auditor (get auditor request))
                        (auditor-data (unwrap! (map-get? auditors auditor) err-not-found))
                    )
                    (map-set auditors auditor (merge auditor-data {
                        is-verified: true
                    }))
                    (ok true)
                )
                (ok true)
            )
        )
    )
)

;; Update reputation score (internal calculation)
(define-private (update-reputation-score (auditor principal))
    (let
        (
            (auditor-data (unwrap! (map-get? auditors auditor) err-not-found))
            (completion-rate (calculate-completion-rate auditor-data))
            (accuracy-rate (calculate-accuracy-rate auditor-data))
            (avg-feedback (calculate-average-feedback auditor-data))
            (verification-bonus (if (get is-verified auditor-data) u20 u0))
            (reputation (+ (+ (+ completion-rate accuracy-rate) avg-feedback) verification-bonus))
        )
        (ok (map-set auditors auditor (merge auditor-data {
            reputation-score: reputation
        })))
    )
)

;; Calculate completion rate (0-30 points)
(define-private (calculate-completion-rate (auditor-data {
    total-audits: uint,
    completed-audits: uint,
    total-vulnerabilities-found: uint,
    accurate-findings: uint,
    total-feedback-score: uint,
    feedback-count: uint,
    reputation-score: uint,
    is-verified: bool
}))
    (if (> (get total-audits auditor-data) u0)
        (/ (* (get completed-audits auditor-data) u30) (get total-audits auditor-data))
        u0
    )
)

;; Calculate accuracy rate (0-30 points)
(define-private (calculate-accuracy-rate (auditor-data {
    total-audits: uint,
    completed-audits: uint,
    total-vulnerabilities-found: uint,
    accurate-findings: uint,
    total-feedback-score: uint,
    feedback-count: uint,
    reputation-score: uint,
    is-verified: bool
}))
    (if (> (get total-vulnerabilities-found auditor-data) u0)
        (/ (* (get accurate-findings auditor-data) u30) (get total-vulnerabilities-found auditor-data))
        u0
    )
)

;; Calculate average feedback (0-30 points, based on 5-star scale)
(define-private (calculate-average-feedback (auditor-data {
    total-audits: uint,
    completed-audits: uint,
    total-vulnerabilities-found: uint,
    accurate-findings: uint,
    total-feedback-score: uint,
    feedback-count: uint,
    reputation-score: uint,
    is-verified: bool
}))
    (if (> (get feedback-count auditor-data) u0)
        (/ (* (get total-feedback-score auditor-data) u30) (* (get feedback-count auditor-data) u5))
        u0
    )
)

;; read only functions

;; Get auditor profile
(define-read-only (get-auditor (auditor principal))
    (ok (map-get? auditors auditor))
)

;; Get audit details
(define-read-only (get-audit (audit-id uint))
    (ok (map-get? audits audit-id))
)

;; Get vulnerability finding
(define-read-only (get-finding (audit-id uint) (finding-id uint))
    (ok (map-get? vulnerability-findings {audit-id: audit-id, finding-id: finding-id}))
)

;; Get client feedback
(define-read-only (get-feedback (audit-id uint))
    (ok (map-get? client-feedback {audit-id: audit-id}))
)

;; Get verification request
(define-read-only (get-verification-request (verification-id uint))
    (ok (map-get? verification-requests verification-id))
)

;; Check if principal is a verifier
(define-read-only (is-verifier (verifier principal))
    (ok (default-to false (map-get? verifiers verifier)))
)

;; Get completion rate percentage
(define-read-only (get-completion-rate (auditor principal))
    (match (map-get? auditors auditor)
        auditor-data
            (if (> (get total-audits auditor-data) u0)
                (ok (/ (* (get completed-audits auditor-data) u100) (get total-audits auditor-data)))
                (ok u0)
            )
        err-not-found
    )
)

;; Get accuracy rate percentage
(define-read-only (get-accuracy-rate (auditor principal))
    (match (map-get? auditors auditor)
        auditor-data
            (if (> (get total-vulnerabilities-found auditor-data) u0)
                (ok (/ (* (get accurate-findings auditor-data) u100) (get total-vulnerabilities-found auditor-data)))
                (ok u0)
            )
        err-not-found
    )
)

;; Get average feedback rating
(define-read-only (get-average-feedback (auditor principal))
    (match (map-get? auditors auditor)
        auditor-data
            (if (> (get feedback-count auditor-data) u0)
                (ok (/ (get total-feedback-score auditor-data) (get feedback-count auditor-data)))
                (ok u0)
            )
        err-not-found
    )
)
