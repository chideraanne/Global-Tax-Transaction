# International Tax Treaty Withholding Manager Contract

A decentralized smart contract system for managing bilateral tax treaties, calculating withholding taxes on cross-border payments, validating tax residency certificates, and maintaining comprehensive transaction records for international compliance reporting.

## Overview

This smart contract provides a complete infrastructure for handling international tax treaty obligations in a decentralized environment. It enables the registration of bilateral tax treaties, configuration of withholding rates, issuance of tax residency certificates, and automated processing of cross-border payments with proper tax withholding calculations.

## Core Features

### Treaty Management
- Register bilateral tax treaties between country pairs
- Configure activation and termination dates
- Update treaty operational status
- Query existing treaty relationships

### Withholding Rate Configuration
- Set withholding rates for specific treaty and income type combinations
- Rates specified in basis points (10000 = 100%)
- Track modification history including block height and modifier principal
- Query applicable rates for any treaty and payment classification

### Tax Residency Certificates
- Issue certificates to principals for specific countries
- Set expiration block heights
- Revoke certificates when necessary
- Validate certificate status and holder information

### Cross-Border Payment Processing
- Automatic calculation of withholding tax based on treaty rates
- Support for optional tax residency certificate validation
- Complete transaction logging for compliance purposes
- Net payment calculation after tax withholding

## Constants and Limits

### Error Codes
- ERR-UNAUTHORIZED-ACCESS (u401): Access denied for non-administrative operations
- ERR-INVALID-COUNTRY-CODE (u402): Country code format validation failed
- ERR-TREATY-NOT-FOUND (u403): No treaty exists for the specified country pair
- ERR-INVALID-INCOME-TYPE (u404): Payment classification validation failed
- ERR-INVALID-WITHHOLDING-RATE (u405): Rate outside acceptable bounds
- ERR-COMPLIANCE-RECORD-EXISTS (u406): Transaction record already exists
- ERR-COMPLIANCE-RECORD-NOT-FOUND (u407): Transaction record not found
- ERR-INVALID-AMOUNT (u408): Payment amount validation failed
- ERR-CERTIFICATE-EXPIRED (u409): Certificate is expired or inactive
- ERR-CERTIFICATE-NOT-FOUND (u410): Certificate does not exist
- ERR-INVALID-TREATY-ID (u411): Treaty identifier outside valid range
- ERR-INVALID-CERTIFICATE-TYPE (u412): Certificate classification validation failed
- ERR-INVALID-PRINCIPAL (u413): Principal address validation failed
- ERR-INVALID-CERTIFICATE-ID (u414): Certificate identifier outside valid range

### Validation Constraints
- Country codes: Maximum 3 ASCII characters
- Income classification: Maximum 50 ASCII characters
- Certificate type: Maximum 20 ASCII characters
- Withholding rate: 0-10000 basis points (0-100%)
- Treaty identifier: 1-999999
- Certificate identifier: 1-999999

## Public Functions

### register-bilateral-treaty
Registers a new bilateral tax treaty between two countries.

Parameters:
- source-country: Three-character country code (string-ascii 3)
- destination-country: Three-character country code (string-ascii 3)
- activation-date: Block height when treaty becomes active (uint)
- termination-date: Block height when treaty terminates (uint)

Returns: Treaty identifier (uint)

Requires: Administrative privileges

### modify-treaty-status
Updates the operational status of an existing treaty.

Parameters:
- source-country: Three-character country code (string-ascii 3)
- destination-country: Three-character country code (string-ascii 3)
- updated-status: New status string (string-ascii 10)

Returns: Success boolean

Requires: Administrative privileges

### configure-withholding-rate
Sets the withholding tax rate for a specific treaty and income type combination.

Parameters:
- treaty-identifier: Unique treaty ID (uint)
- payment-classification: Income type descriptor (string-ascii 50)
- rate-in-basis-points: Withholding rate where 10000 = 100% (uint)

Returns: Success boolean

Requires: Administrative privileges

### issue-residency-certificate
Issues a tax residency certificate to a principal.

Parameters:
- certificate-holder: Principal address receiving the certificate
- residency-country: Three-character country code (string-ascii 3)
- certificate-classification: Certificate type (string-ascii 20)
- expiration-block-height: Block height when certificate expires (uint)

Returns: Certificate identifier (uint)

Requires: Administrative privileges

### revoke-residency-certificate
Revokes a previously issued tax residency certificate.

Parameters:
- certificate-identifier: Unique certificate ID (uint)

Returns: Success boolean

Requires: Administrative privileges

### process-cross-border-payment
Processes an international payment with automatic tax withholding calculation.

Parameters:
- payment-recipient: Principal address receiving the payment
- originator-country: Three-character country code (string-ascii 3)
- recipient-country: Three-character country code (string-ascii 3)
- payment-classification: Income type descriptor (string-ascii 50)
- gross-payment-amount: Payment amount before withholding (uint)
- certificate-reference: Optional certificate ID for validation (optional uint)

Returns: Object containing transaction-identifier, withheld-tax-amount, and net-payment-amount

## Read-Only Functions

### query-withholding-rate
Retrieves the configured withholding rate for a treaty and income type.

Parameters:
- treaty-identifier: Unique treaty ID (uint)
- payment-classification: Income type descriptor (string-ascii 50)

Returns: Optional rate data including rate-in-basis-points, last-modification-block, and modified-by-principal

### query-bilateral-treaty
Retrieves bilateral treaty information between two countries.

Parameters:
- source-country: Three-character country code (string-ascii 3)
- destination-country: Three-character country code (string-ascii 3)

Returns: Optional treaty data including treaty-identifier, activation-date, termination-date, and treaty-status

### query-transaction-record
Retrieves complete transaction details by identifier.

Parameters:
- transaction-identifier: Unique transaction ID (uint)

Returns: Optional transaction record with all payment details

### query-certificate-details
Retrieves certificate information by identifier.

Parameters:
- certificate-identifier: Unique certificate ID (uint)

Returns: Optional certificate data including holder, country, classification, issuance and expiration blocks, and status

### query-contract-metadata
Retrieves current contract state and metadata.

Returns: Object containing next identifier values for treaties, transactions, and certificates, plus the administrative authority address

### validate-payment-compliance
Validates all compliance prerequisites before processing a payment.

Parameters:
- source-country: Three-character country code (string-ascii 3)
- destination-country: Three-character country code (string-ascii 3)
- payment-classification: Income type descriptor (string-ascii 50)
- certificate-reference: Optional certificate ID for validation (optional uint)

Returns: Object indicating treaty-exists, rate-configured, certificate-valid, and applicable-rate

## Data Structures

### bilateral-tax-treaties Map
Key: source-country, destination-country
Value: treaty-identifier, activation-date, termination-date, treaty-status

### treaty-withholding-rates Map
Key: treaty-identifier, payment-classification
Value: rate-in-basis-points, last-modification-block, modified-by-principal

### cross-border-transaction-records Map
Key: transaction-identifier
Value: Complete payment details including originator, recipient, countries, classification, amounts, rates, and certificate reference

### tax-residency-certificates Map
Key: certificate-identifier
Value: certificate-holder, residency-country, certificate-classification, issuance-block-height, expiration-block-height, certificate-status

## Usage Examples

### Setting Up a Tax Treaty
1. Register bilateral treaty between countries
2. Configure withholding rates for various income types (dividends, interest, royalties, etc.)
3. Issue tax residency certificates to eligible principals

### Processing Payments
1. Validate compliance prerequisites using validate-payment-compliance
2. Call process-cross-border-payment with payment details
3. System automatically calculates withholding tax and net payment
4. Transaction is logged for compliance reporting

## Security Considerations

- Only the administrative authority can perform treaty and certificate management operations
- All principals must pass validation checks (no burn addresses)
- Certificates are validated for expiration and active status during payment processing
- All input parameters undergo strict validation before processing
- Transaction records are immutable once created

## Compliance Features

- Complete audit trail of all cross-border transactions
- Certificate validation ensures treaty benefit eligibility
- Configurable rates accommodate various treaty provisions
- Block height tracking for temporal compliance verification
- Support for certificate revocation when circumstances change