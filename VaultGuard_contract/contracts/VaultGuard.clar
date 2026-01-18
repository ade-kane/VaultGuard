;; title: VaultGuard
;; version: 1.0.0
;; summary: Decentralized oracle network for scoring digital asset custody providers
;; description: A reputation system that assigns high-security reputation tokens
;;              to custody providers based on on-chain proofs submitted by authorized oracles

;; =====================================
;; TRAITS
;; =====================================

;; =====================================
;; TOKEN DEFINITIONS
;; =====================================

;; Reputation token for custody providers - non-fungible, each represents a verified score
(define-non-fungible-token reputation-token uint)

;; =====================================
;; CONSTANTS
;; =====================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-ORACLE (err u101))
(define-constant ERR-NOT-ORACLE (err u102))
(define-constant ERR-PROVIDER-NOT-FOUND (err u103))
(define-constant ERR-INVALID-SCORE (err u104))
(define-constant ERR-PROOF-ALREADY-SUBMITTED (err u105))
(define-constant ERR-PROVIDER-ALREADY-EXISTS (err u106))
(define-constant ERR-INSUFFICIENT-PROOFS (err u107))
(define-constant ERR-TOKEN-NOT-FOUND (err u108))
(define-constant ERR-INVALID-PROOF-TYPE (err u109))

;; Score thresholds
(define-constant MIN-SCORE u0)
(define-constant MAX-SCORE u100)
(define-constant HIGH-SECURITY-THRESHOLD u80)

;; Minimum oracle confirmations required for score finalization
(define-constant MIN-ORACLE-CONFIRMATIONS u3)

;; Proof types
(define-constant PROOF-TYPE-AUDIT u1)
(define-constant PROOF-TYPE-INSURANCE u2)
(define-constant PROOF-TYPE-RESERVES u3)
(define-constant PROOF-TYPE-SECURITY u4)

;; =====================================
;; DATA VARIABLES
;; =====================================

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Token ID counter
(define-data-var token-id-counter uint u0)

;; Total registered providers
(define-data-var total-providers uint u0)

;; Total active oracles
(define-data-var total-oracles uint u0)

;; =====================================
;; DATA MAPS
;; =====================================

;; Authorized oracles
(define-map oracles principal bool)

;; Custody provider information
(define-map providers
    principal
    {
        name: (string-ascii 64),
        registered-at: uint,
        total-proofs: uint,
        current-score: uint,
        is-high-security: bool,
        token-id: (optional uint)
    }
)

;; Proof submissions by oracles for providers
;; Key: {provider, oracle, proof-type}
(define-map proof-submissions
    { provider: principal, oracle: principal, proof-type: uint }
    {
        score: uint,
        submitted-at: uint,
        proof-hash: (buff 32)
    }
)

;; Aggregated scores per provider per proof type
(define-map aggregated-scores
    { provider: principal, proof-type: uint }
    {
        total-score: uint,
        submission-count: uint
    }
)

;; Token metadata
(define-map token-metadata
    uint
    {
        provider: principal,
        score: uint,
        issued-at: uint,
        proof-count: uint
    }
)

;; =====================================
;; PRIVATE FUNCTIONS
;; =====================================

;; Check if caller is contract owner
(define-private (is-contract-owner)
    (is-eq tx-sender (var-get contract-owner))
)

;; Check if principal is an authorized oracle
(define-private (is-oracle (oracle principal))
    (default-to false (map-get? oracles oracle))
)

;; Validate proof type
(define-private (is-valid-proof-type (proof-type uint))
    (or
        (is-eq proof-type PROOF-TYPE-AUDIT)
        (or
            (is-eq proof-type PROOF-TYPE-INSURANCE)
            (or
                (is-eq proof-type PROOF-TYPE-RESERVES)
                (is-eq proof-type PROOF-TYPE-SECURITY)
            )
        )
    )
)

;; Calculate average score from total and count
(define-private (calculate-average (total uint) (count uint))
    (if (is-eq count u0)
        u0
        (/ total count)
    )
)

;; Get next token ID
(define-private (get-next-token-id)
    (let ((current-id (var-get token-id-counter)))
        (var-set token-id-counter (+ current-id u1))
        current-id
    )
)

;; =====================================
;; PUBLIC FUNCTIONS
;; =====================================

;; Transfer contract ownership
(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

;; Add a new oracle
(define-public (add-oracle (oracle principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (not (is-oracle oracle)) ERR-ALREADY-ORACLE)
        (map-set oracles oracle true)
        (var-set total-oracles (+ (var-get total-oracles) u1))
        (print { event: "oracle-added", oracle: oracle })
        (ok true)
    )
)

;; Remove an oracle
(define-public (remove-oracle (oracle principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (is-oracle oracle) ERR-NOT-ORACLE)
        (map-delete oracles oracle)
        (var-set total-oracles (- (var-get total-oracles) u1))
        (print { event: "oracle-removed", oracle: oracle })
        (ok true)
    )
)

;; Register a new custody provider
(define-public (register-provider (provider principal) (name (string-ascii 64)))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? providers provider)) ERR-PROVIDER-ALREADY-EXISTS)
        (map-set providers provider {
            name: name,
            registered-at: stacks-block-height,
            total-proofs: u0,
            current-score: u0,
            is-high-security: false,
            token-id: none
        })
        (var-set total-providers (+ (var-get total-providers) u1))
        (print { event: "provider-registered", provider: provider, name: name })
        (ok true)
    )
)

;; Submit a proof score for a provider (oracle only)
(define-public (submit-proof
    (provider principal)
    (proof-type uint)
    (score uint)
    (proof-hash (buff 32)))
    (let (
        (oracle tx-sender)
        (submission-key { provider: provider, oracle: oracle, proof-type: proof-type })
        (agg-key { provider: provider, proof-type: proof-type })
        (provider-data (map-get? providers provider))
        (current-agg (default-to { total-score: u0, submission-count: u0 }
                        (map-get? aggregated-scores agg-key)))
    )
        ;; Validations
        (asserts! (is-oracle oracle) ERR-NOT-ORACLE)
        (asserts! (is-some provider-data) ERR-PROVIDER-NOT-FOUND)
        (asserts! (is-valid-proof-type proof-type) ERR-INVALID-PROOF-TYPE)
        (asserts! (and (>= score MIN-SCORE) (<= score MAX-SCORE)) ERR-INVALID-SCORE)
        (asserts! (is-none (map-get? proof-submissions submission-key)) ERR-PROOF-ALREADY-SUBMITTED)

        ;; Store the proof submission
        (map-set proof-submissions submission-key {
            score: score,
            submitted-at: stacks-block-height,
            proof-hash: proof-hash
        })

        ;; Update aggregated scores
        (map-set aggregated-scores agg-key {
            total-score: (+ (get total-score current-agg) score),
            submission-count: (+ (get submission-count current-agg) u1)
        })

        ;; Update provider proof count
        (match provider-data
            data (map-set providers provider (merge data {
                total-proofs: (+ (get total-proofs data) u1)
            }))
            false
        )

        (print {
            event: "proof-submitted",
            provider: provider,
            oracle: oracle,
            proof-type: proof-type,
            score: score
        })
        (ok true)
    )
)

;; Finalize provider score and potentially mint reputation token
(define-public (finalize-score (provider principal))
    (let (
        (provider-data (unwrap! (map-get? providers provider) ERR-PROVIDER-NOT-FOUND))
        ;; Get aggregated scores for each proof type
        (audit-agg (default-to { total-score: u0, submission-count: u0 }
                    (map-get? aggregated-scores { provider: provider, proof-type: PROOF-TYPE-AUDIT })))
        (insurance-agg (default-to { total-score: u0, submission-count: u0 }
                    (map-get? aggregated-scores { provider: provider, proof-type: PROOF-TYPE-INSURANCE })))
        (reserves-agg (default-to { total-score: u0, submission-count: u0 }
                    (map-get? aggregated-scores { provider: provider, proof-type: PROOF-TYPE-RESERVES })))
        (security-agg (default-to { total-score: u0, submission-count: u0 }
                    (map-get? aggregated-scores { provider: provider, proof-type: PROOF-TYPE-SECURITY })))
        ;; Calculate total submissions
        (total-submissions (+
            (get submission-count audit-agg)
            (+ (get submission-count insurance-agg)
               (+ (get submission-count reserves-agg)
                  (get submission-count security-agg)))))
        ;; Calculate weighted average score
        (total-score-sum (+
            (get total-score audit-agg)
            (+ (get total-score insurance-agg)
               (+ (get total-score reserves-agg)
                  (get total-score security-agg)))))
        (final-score (calculate-average total-score-sum total-submissions))
        (is-high-security (>= final-score HIGH-SECURITY-THRESHOLD))
    )
        ;; Require minimum oracle confirmations
        (asserts! (>= total-submissions MIN-ORACLE-CONFIRMATIONS) ERR-INSUFFICIENT-PROOFS)

        ;; Update provider with final score
        (map-set providers provider (merge provider-data {
            current-score: final-score,
            is-high-security: is-high-security
        }))

        ;; If high security and no token yet, mint reputation token
        (if (and is-high-security (is-none (get token-id provider-data)))
            (let ((new-token-id (get-next-token-id)))
                (try! (nft-mint? reputation-token new-token-id provider))
                (map-set token-metadata new-token-id {
                    provider: provider,
                    score: final-score,
                    issued-at: stacks-block-height,
                    proof-count: total-submissions
                })
                (map-set providers provider (merge provider-data {
                    current-score: final-score,
                    is-high-security: is-high-security,
                    token-id: (some new-token-id)
                }))
                (print {
                    event: "reputation-token-minted",
                    provider: provider,
                    token-id: new-token-id,
                    score: final-score
                })
                (ok { score: final-score, token-minted: true, token-id: (some new-token-id) })
            )
            (begin
                (print {
                    event: "score-finalized",
                    provider: provider,
                    score: final-score,
                    is-high-security: is-high-security
                })
                (ok { score: final-score, token-minted: false, token-id: (get token-id provider-data) })
            )
        )
    )
)

;; =====================================
;; READ ONLY FUNCTIONS
;; =====================================

;; Get contract owner
(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

;; Check if address is an oracle
(define-read-only (check-is-oracle (address principal))
    (is-oracle address)
)

;; Get provider information
(define-read-only (get-provider (provider principal))
    (map-get? providers provider)
)

;; Get proof submission details
(define-read-only (get-proof-submission (provider principal) (oracle principal) (proof-type uint))
    (map-get? proof-submissions { provider: provider, oracle: oracle, proof-type: proof-type })
)

;; Get aggregated score for a proof type
(define-read-only (get-aggregated-score (provider principal) (proof-type uint))
    (map-get? aggregated-scores { provider: provider, proof-type: proof-type })
)

;; Get token metadata
(define-read-only (get-token-info (token-id uint))
    (map-get? token-metadata token-id)
)

;; Get token owner (standard NFT function)
(define-read-only (get-owner (token-id uint))
    (ok (nft-get-owner? reputation-token token-id))
)

;; Get total registered providers
(define-read-only (get-total-providers)
    (var-get total-providers)
)

;; Get total active oracles
(define-read-only (get-total-oracles)
    (var-get total-oracles)
)

;; Get high security threshold
(define-read-only (get-high-security-threshold)
    HIGH-SECURITY-THRESHOLD
)

;; Check if provider has high security status
(define-read-only (is-high-security-provider (provider principal))
    (match (map-get? providers provider)
        data (get is-high-security data)
        false
    )
)

;; Get provider's current score
(define-read-only (get-provider-score (provider principal))
    (match (map-get? providers provider)
        data (some (get current-score data))
        none
    )
)

;; Get the last token ID minted
(define-read-only (get-last-token-id)
    (if (> (var-get token-id-counter) u0)
        (ok (- (var-get token-id-counter) u1))
        ERR-TOKEN-NOT-FOUND
    )
)
