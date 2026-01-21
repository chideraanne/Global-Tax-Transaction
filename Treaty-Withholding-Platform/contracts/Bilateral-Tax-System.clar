;; International Tax Treaty Withholding Manager Contract
;; A decentralized system for managing bilateral tax treaties, calculating withholding taxes
;; on cross-border payments, validating tax residency certificates, and maintaining
;; comprehensive transaction records for international compliance reporting.

;; Access control error codes
(define-constant ERR-UNAUTHORIZED-ACCESS (err u401))
(define-constant ERR-INVALID-PRINCIPAL (err u413))

;; Geographic and treaty-related errors
(define-constant ERR-INVALID-COUNTRY-CODE (err u402))
(define-constant ERR-TREATY-NOT-FOUND (err u403))
(define-constant ERR-INVALID-TREATY-ID (err u411))

;; Payment classification and rate errors
(define-constant ERR-INVALID-INCOME-TYPE (err u404))
(define-constant ERR-INVALID-WITHHOLDING-RATE (err u405))
(define-constant ERR-INVALID-AMOUNT (err u408))

;; Transaction logging errors
(define-constant ERR-COMPLIANCE-RECORD-EXISTS (err u406))
(define-constant ERR-COMPLIANCE-RECORD-NOT-FOUND (err u407))

;; Certificate validation errors
(define-constant ERR-CERTIFICATE-EXPIRED (err u409))
(define-constant ERR-CERTIFICATE-NOT-FOUND (err u410))
(define-constant ERR-INVALID-CERTIFICATE-TYPE (err u412))
(define-constant ERR-INVALID-CERTIFICATE-ID (err u414))

;; Basis points represent percentages where 10000 = 100%
(define-constant maximum-withholding-rate-basis-points u10000)
(define-constant minimum-withholding-rate-basis-points u0)

;; Character length constraints for input validation
(define-constant maximum-country-code-characters u3)
(define-constant maximum-income-classification-characters u50)
(define-constant maximum-certificate-type-characters u20)

;; Valid numerical ranges for unique identifiers
(define-constant minimum-treaty-identifier u1)
(define-constant maximum-treaty-identifier u999999)
(define-constant minimum-certificate-identifier u1)
(define-constant maximum-certificate-identifier u999999)

;; Administrative authority for the contract
(define-constant administrative-authority tx-sender)

;; Bilateral tax treaty registry mapping country pairs to treaty details
(define-map bilateral-tax-treaties
  {
    source-country: (string-ascii 3),
    destination-country: (string-ascii 3)
  }
  {
    treaty-identifier: uint,
    activation-date: uint,
    termination-date: uint,
    treaty-status: (string-ascii 10)
  }
)

;; Withholding tax rates indexed by treaty and payment classification
(define-map treaty-withholding-rates
  {
    treaty-identifier: uint,
    payment-classification: (string-ascii 50)
  }
  {
    rate-in-basis-points: uint,
    last-modification-block: uint,
    modified-by-principal: principal
  }
)

;; Comprehensive log of all processed cross-border transactions
(define-map cross-border-transaction-records
  {
    transaction-identifier: uint
  }
  {
    payment-originator: principal,
    payment-recipient: principal,
    originator-country: (string-ascii 3),
    recipient-country: (string-ascii 3),
    payment-classification: (string-ascii 50),
    gross-payment-amount: uint,
    applied-withholding-rate: uint,
    withheld-tax-amount: uint,
    net-payment-amount: uint,
    processing-block-height: uint,
    certificate-reference: (optional uint)
  }
)

;; Tax residency certificates enabling treaty benefits
(define-map tax-residency-certificates
  {
    certificate-identifier: uint
  }
  {
    certificate-holder: principal,
    residency-country: (string-ascii 3),
    certificate-classification: (string-ascii 20),
    issuance-block-height: uint,
    expiration-block-height: uint,
    certificate-status: (string-ascii 10)
  }
)

;; Sequential counter for treaty identifier generation
(define-data-var treaty-identifier-sequence uint u1)

;; Sequential counter for transaction identifier generation
(define-data-var transaction-identifier-sequence uint u1)

;; Sequential counter for certificate identifier generation
(define-data-var certificate-identifier-sequence uint u1)

;; Verify if the transaction sender has administrative privileges
(define-private (has-administrative-privileges)
  (is-eq tx-sender administrative-authority)
)

;; Validate country code format and length requirements
(define-private (validate-country-code (country-code (string-ascii 3)))
  (and 
    (> (len country-code) u0)
    (<= (len country-code) maximum-country-code-characters)
    (is-eq (len (unwrap-panic (as-max-len? country-code u3))) (len country-code))
  )
)

;; Validate income type classification format and length
(define-private (validate-payment-classification (payment-type (string-ascii 50)))
  (and 
    (> (len payment-type) u0)
    (<= (len payment-type) maximum-income-classification-characters)
    (is-eq (len (unwrap-panic (as-max-len? payment-type u50))) (len payment-type))
  )
)

;; Verify withholding rate falls within acceptable boundaries
(define-private (validate-withholding-rate (rate-in-basis-points uint))
  (and 
    (>= rate-in-basis-points minimum-withholding-rate-basis-points)
    (<= rate-in-basis-points maximum-withholding-rate-basis-points)
  )
)

;; Ensure payment amount is positive and non-zero
(define-private (validate-payment-amount (payment-amount uint))
  (> payment-amount u0)
)

;; Confirm treaty identifier is within valid range
(define-private (validate-treaty-identifier (identifier uint))
  (and 
    (>= identifier minimum-treaty-identifier)
    (<= identifier maximum-treaty-identifier)
  )
)

;; Validate certificate type classification format
(define-private (validate-certificate-classification (classification (string-ascii 20)))
  (and 
    (> (len classification) u0)
    (<= (len classification) maximum-certificate-type-characters)
    (is-eq (len (unwrap-panic (as-max-len? classification u20))) (len classification))
  )
)

;; Confirm certificate identifier is within valid range
(define-private (validate-certificate-identifier (identifier uint))
  (and 
    (>= identifier minimum-certificate-identifier)
    (<= identifier maximum-certificate-identifier)
  )
)

;; Verify principal address is legitimate and not a burn address
(define-private (validate-principal-address (wallet-address principal))
  (not (is-eq wallet-address 'SP000000000000000000002Q6VF78))
)

;; Register a new bilateral tax treaty between two jurisdictions
(define-public (register-bilateral-treaty 
  (source-country (string-ascii 3))
  (destination-country (string-ascii 3))
  (activation-date uint)
  (termination-date uint))
  (let
    (
      (assigned-identifier (var-get treaty-identifier-sequence))
      (normalized-source (unwrap! (as-max-len? source-country u3) ERR-INVALID-COUNTRY-CODE))
      (normalized-destination (unwrap! (as-max-len? destination-country u3) ERR-INVALID-COUNTRY-CODE))
    )
    (asserts! (has-administrative-privileges) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-country-code source-country) ERR-INVALID-COUNTRY-CODE)
    (asserts! (validate-country-code destination-country) ERR-INVALID-COUNTRY-CODE)
    (asserts! (< activation-date termination-date) ERR-INVALID-AMOUNT)
    
    (map-set bilateral-tax-treaties
      {source-country: normalized-source, destination-country: normalized-destination}
      {
        treaty-identifier: assigned-identifier,
        activation-date: activation-date,
        termination-date: termination-date,
        treaty-status: "active"
      }
    )
    
    (var-set treaty-identifier-sequence (+ assigned-identifier u1))
    (ok assigned-identifier)
  )
)

;; Modify the operational status of an existing treaty
(define-public (modify-treaty-status 
  (source-country (string-ascii 3))
  (destination-country (string-ascii 3))
  (updated-status (string-ascii 10)))
  (let
    (
      (normalized-source (unwrap! (as-max-len? source-country u3) ERR-INVALID-COUNTRY-CODE))
      (normalized-destination (unwrap! (as-max-len? destination-country u3) ERR-INVALID-COUNTRY-CODE))
      (existing-treaty (map-get? bilateral-tax-treaties {source-country: normalized-source, destination-country: normalized-destination}))
    )
    (asserts! (has-administrative-privileges) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-country-code source-country) ERR-INVALID-COUNTRY-CODE)
    (asserts! (validate-country-code destination-country) ERR-INVALID-COUNTRY-CODE)
    (asserts! (is-some existing-treaty) ERR-TREATY-NOT-FOUND)
    
    (map-set bilateral-tax-treaties
      {source-country: normalized-source, destination-country: normalized-destination}
      (merge (unwrap-panic existing-treaty) {treaty-status: updated-status})
    )
    (ok true)
  )
)

;; Configure withholding tax rate for specific treaty and income type
(define-public (configure-withholding-rate 
  (treaty-identifier uint)
  (payment-classification (string-ascii 50))
  (rate-in-basis-points uint))
  (let
    (
      (normalized-classification (unwrap! (as-max-len? payment-classification u50) ERR-INVALID-INCOME-TYPE))
    )
    (asserts! (has-administrative-privileges) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-treaty-identifier treaty-identifier) ERR-INVALID-TREATY-ID)
    (asserts! (validate-payment-classification payment-classification) ERR-INVALID-INCOME-TYPE)
    (asserts! (validate-withholding-rate rate-in-basis-points) ERR-INVALID-WITHHOLDING-RATE)
    
    (map-set treaty-withholding-rates
      {treaty-identifier: treaty-identifier, payment-classification: normalized-classification}
      {
        rate-in-basis-points: rate-in-basis-points,
        last-modification-block: block-height,
        modified-by-principal: tx-sender
      }
    )
    (ok true)
  )
)

;; Query the applicable withholding rate for a treaty and income type
(define-read-only (query-withholding-rate (treaty-identifier uint) (payment-classification (string-ascii 50)))
  (let
    (
      (normalized-classification (unwrap! (as-max-len? payment-classification u50) ERR-INVALID-INCOME-TYPE))
    )
    (asserts! (validate-treaty-identifier treaty-identifier) ERR-INVALID-TREATY-ID)
    (asserts! (validate-payment-classification payment-classification) ERR-INVALID-INCOME-TYPE)
    (ok (map-get? treaty-withholding-rates {treaty-identifier: treaty-identifier, payment-classification: normalized-classification}))
  )
)

;; Issue a new tax residency certificate to an individual or entity
(define-public (issue-residency-certificate 
  (certificate-holder principal)
  (residency-country (string-ascii 3))
  (certificate-classification (string-ascii 20))
  (expiration-block-height uint))
  (let
    (
      (assigned-identifier (var-get certificate-identifier-sequence))
      (normalized-country (unwrap! (as-max-len? residency-country u3) ERR-INVALID-COUNTRY-CODE))
      (normalized-classification (unwrap! (as-max-len? certificate-classification u20) ERR-INVALID-CERTIFICATE-TYPE))
    )
    (asserts! (has-administrative-privileges) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-principal-address certificate-holder) ERR-INVALID-PRINCIPAL)
    (asserts! (validate-country-code residency-country) ERR-INVALID-COUNTRY-CODE)
    (asserts! (validate-certificate-classification certificate-classification) ERR-INVALID-CERTIFICATE-TYPE)
    (asserts! (> expiration-block-height block-height) ERR-CERTIFICATE-EXPIRED)
    
    (map-set tax-residency-certificates
      {certificate-identifier: assigned-identifier}
      {
        certificate-holder: certificate-holder,
        residency-country: normalized-country,
        certificate-classification: normalized-classification,
        issuance-block-height: block-height,
        expiration-block-height: expiration-block-height,
        certificate-status: "active"
      }
    )
    
    (var-set certificate-identifier-sequence (+ assigned-identifier u1))
    (ok assigned-identifier)
  )
)

;; Revoke a previously issued tax residency certificate
(define-public (revoke-residency-certificate (certificate-identifier uint))
  (let
    (
      (existing-certificate (map-get? tax-residency-certificates {certificate-identifier: certificate-identifier}))
    )
    (asserts! (has-administrative-privileges) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-certificate-identifier certificate-identifier) ERR-INVALID-CERTIFICATE-ID)
    (asserts! (is-some existing-certificate) ERR-CERTIFICATE-NOT-FOUND)
    
    (map-set tax-residency-certificates
      {certificate-identifier: certificate-identifier}
      (merge (unwrap-panic existing-certificate) {certificate-status: "revoked"})
    )
    (ok true)
  )
)

;; Compute tax withholding from gross amount using basis points
(define-private (compute-withholding-tax (gross-payment uint) (rate-basis-points uint))
  (/ (* gross-payment rate-basis-points) u10000)
)

;; Locate the treaty identifier for a specific country pair
(define-private (locate-treaty-identifier (source-country (string-ascii 3)) (destination-country (string-ascii 3)))
  (let
    (
      (normalized-source (unwrap! (as-max-len? source-country u3) ERR-INVALID-COUNTRY-CODE))
      (normalized-destination (unwrap! (as-max-len? destination-country u3) ERR-INVALID-COUNTRY-CODE))
    )
    (asserts! (validate-country-code source-country) ERR-INVALID-COUNTRY-CODE)
    (asserts! (validate-country-code destination-country) ERR-INVALID-COUNTRY-CODE)
    (ok (match (map-get? bilateral-tax-treaties {source-country: normalized-source, destination-country: normalized-destination})
      located-treaty (some (get treaty-identifier located-treaty))
      none
    ))
  )
)

;; Process international payment with automatic tax withholding calculation
(define-public (process-cross-border-payment 
  (payment-recipient principal)
  (originator-country (string-ascii 3))
  (recipient-country (string-ascii 3))
  (payment-classification (string-ascii 50))
  (gross-payment-amount uint)
  (certificate-reference (optional uint)))
  (let
    (
      (assigned-transaction-id (var-get transaction-identifier-sequence))
      (normalized-source (unwrap! (as-max-len? originator-country u3) ERR-INVALID-COUNTRY-CODE))
      (normalized-destination (unwrap! (as-max-len? recipient-country u3) ERR-INVALID-COUNTRY-CODE))
      (normalized-classification (unwrap! (as-max-len? payment-classification u50) ERR-INVALID-INCOME-TYPE))
      (treaty-lookup-result (unwrap! (locate-treaty-identifier originator-country recipient-country) ERR-TREATY-NOT-FOUND))
      (located-treaty-id (unwrap! treaty-lookup-result ERR-TREATY-NOT-FOUND))
      (rate-lookup-result (unwrap! (query-withholding-rate located-treaty-id payment-classification) ERR-INVALID-INCOME-TYPE))
      (retrieved-rate-data (unwrap! rate-lookup-result ERR-INVALID-INCOME-TYPE))
      (effective-rate (get rate-in-basis-points retrieved-rate-data))
      (calculated-tax (compute-withholding-tax gross-payment-amount effective-rate))
      (net-payment (- gross-payment-amount calculated-tax))
    )
    (asserts! (validate-principal-address payment-recipient) ERR-INVALID-PRINCIPAL)
    (asserts! (validate-country-code originator-country) ERR-INVALID-COUNTRY-CODE)
    (asserts! (validate-country-code recipient-country) ERR-INVALID-COUNTRY-CODE)
    (asserts! (validate-payment-classification payment-classification) ERR-INVALID-INCOME-TYPE)
    (asserts! (validate-payment-amount gross-payment-amount) ERR-INVALID-AMOUNT)
    
    ;; Validate certificate if provided
    (match certificate-reference
      cert-id (begin
        (asserts! (validate-certificate-identifier cert-id) ERR-INVALID-CERTIFICATE-ID)
        (let
          (
            (certificate-details (unwrap! (map-get? tax-residency-certificates {certificate-identifier: cert-id}) ERR-CERTIFICATE-NOT-FOUND))
          )
          (asserts! (is-eq (get certificate-holder certificate-details) payment-recipient) ERR-UNAUTHORIZED-ACCESS)
          (asserts! (> (get expiration-block-height certificate-details) block-height) ERR-CERTIFICATE-EXPIRED)
          (asserts! (is-eq (get certificate-status certificate-details) "active") ERR-CERTIFICATE-EXPIRED)
          true
        )
      )
      true
    )
    
    (map-set cross-border-transaction-records
      {transaction-identifier: assigned-transaction-id}
      {
        payment-originator: tx-sender,
        payment-recipient: payment-recipient,
        originator-country: normalized-source,
        recipient-country: normalized-destination,
        payment-classification: normalized-classification,
        gross-payment-amount: gross-payment-amount,
        applied-withholding-rate: effective-rate,
        withheld-tax-amount: calculated-tax,
        net-payment-amount: net-payment,
        processing-block-height: block-height,
        certificate-reference: certificate-reference
      }
    )
    
    (var-set transaction-identifier-sequence (+ assigned-transaction-id u1))
    (ok {
      transaction-identifier: assigned-transaction-id,
      withheld-tax-amount: calculated-tax,
      net-payment-amount: net-payment
    })
  )
)

;; Retrieve bilateral treaty information between two countries
(define-read-only (query-bilateral-treaty (source-country (string-ascii 3)) (destination-country (string-ascii 3)))
  (let
    (
      (normalized-source (unwrap! (as-max-len? source-country u3) ERR-INVALID-COUNTRY-CODE))
      (normalized-destination (unwrap! (as-max-len? destination-country u3) ERR-INVALID-COUNTRY-CODE))
    )
    (asserts! (validate-country-code source-country) ERR-INVALID-COUNTRY-CODE)
    (asserts! (validate-country-code destination-country) ERR-INVALID-COUNTRY-CODE)
    (ok (map-get? bilateral-tax-treaties {source-country: normalized-source, destination-country: normalized-destination}))
  )
)

;; Retrieve complete transaction details by identifier
(define-read-only (query-transaction-record (transaction-identifier uint))
  (ok (map-get? cross-border-transaction-records {transaction-identifier: transaction-identifier}))
)

;; Retrieve certificate details by identifier
(define-read-only (query-certificate-details (certificate-identifier uint))
  (begin
    (asserts! (validate-certificate-identifier certificate-identifier) ERR-INVALID-CERTIFICATE-ID)
    (ok (map-get? tax-residency-certificates {certificate-identifier: certificate-identifier}))
  )
)

;; Retrieve current contract state and metadata
(define-read-only (query-contract-metadata)
  (ok {
    next-treaty-identifier: (var-get treaty-identifier-sequence),
    next-transaction-identifier: (var-get transaction-identifier-sequence),
    next-certificate-identifier: (var-get certificate-identifier-sequence),
    administrative-authority: administrative-authority
  })
)

;; Validate compliance prerequisites before processing payment
(define-read-only (validate-payment-compliance 
  (source-country (string-ascii 3))
  (destination-country (string-ascii 3))
  (payment-classification (string-ascii 50))
  (certificate-reference (optional uint)))
  (let
    (
      (normalized-source (unwrap! (as-max-len? source-country u3) ERR-INVALID-COUNTRY-CODE))
      (normalized-destination (unwrap! (as-max-len? destination-country u3) ERR-INVALID-COUNTRY-CODE))
      (normalized-classification (unwrap! (as-max-len? payment-classification u50) ERR-INVALID-INCOME-TYPE))
      (treaty-lookup-result (unwrap! (locate-treaty-identifier source-country destination-country) ERR-TREATY-NOT-FOUND))
    )
    (asserts! (validate-country-code source-country) ERR-INVALID-COUNTRY-CODE)
    (asserts! (validate-country-code destination-country) ERR-INVALID-COUNTRY-CODE)
    (asserts! (validate-payment-classification payment-classification) ERR-INVALID-INCOME-TYPE)
    
    (match certificate-reference
      provided-certificate-id (asserts! (validate-certificate-identifier provided-certificate-id) ERR-INVALID-CERTIFICATE-ID)
      true
    )
    
    (match treaty-lookup-result
      located-treaty-id (let
        (
          (rate-lookup-result (unwrap! (query-withholding-rate located-treaty-id payment-classification) ERR-INVALID-INCOME-TYPE))
          (retrieved-rate-data rate-lookup-result)
          (certificate-validity (match certificate-reference
            provided-certificate-id (match (map-get? tax-residency-certificates {certificate-identifier: provided-certificate-id})
              certificate-details (and
                (> (get expiration-block-height certificate-details) block-height)
                (is-eq (get certificate-status certificate-details) "active")
              )
              false
            )
            true
          ))
        )
        (ok {
          treaty-exists: true,
          rate-configured: (is-some retrieved-rate-data),
          certificate-valid: certificate-validity,
          applicable-rate: (match retrieved-rate-data
            located-rate (some (get rate-in-basis-points located-rate))
            none
          )
        })
      )
      (ok {
        treaty-exists: false,
        rate-configured: false,
        certificate-valid: false,
        applicable-rate: none
      })
    )
  )
)