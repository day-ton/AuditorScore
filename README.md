# AuditorScore

A Clarity smart contract for the Stacks blockchain that provides a decentralized reputation system for security auditors. The contract tracks audit completion rates, vulnerability finding accuracy, and client feedback with multi-signature credibility verification.

## Overview

AuditorScore creates a transparent and verifiable reputation system for security auditors in the blockchain ecosystem. Auditors build their reputation through completed audits, accurate vulnerability findings, and positive client feedback. The contract includes a multi-signature verification system to ensure credibility and prevent reputation manipulation.

## Features

### Auditor Profile Management
- Register as an auditor with a comprehensive profile
- Track total audits, completed audits, and vulnerabilities found
- Monitor accurate findings and client feedback scores
- Automatic reputation score calculation based on multiple metrics
- Multi-signature credibility verification status

### Audit Lifecycle Management
- Create new audit engagements with client information
- Track audit progress and completion status
- Record vulnerability findings with severity levels
- Complete audits with final vulnerability counts
- Immutable audit history stored on-chain

### Vulnerability Tracking
- Document individual vulnerability findings per audit
- Include severity classifications and detailed descriptions
- Client verification of finding accuracy
- Track verification status and verifier identity
- Accuracy metrics contribute to auditor reputation

### Client Feedback System
- 5-star rating system for completed audits
- Written feedback with up to 500 characters
- Timestamped feedback records
- Only authorized clients can submit feedback
- Average feedback scores influence reputation

### Multi-Signature Credibility Verification
- Request verification of auditor credentials
- Requires minimum 3 signatures from trusted verifiers
- Owner-controlled verifier management
- Verification bonus added to reputation score
- One verification request per auditor

### Reputation Scoring Algorithm
The reputation score (0-110 points) is calculated from:
- **Completion Rate** (0-30 points): Percentage of audits completed
- **Accuracy Rate** (0-30 points): Percentage of verified accurate findings
- **Average Feedback** (0-30 points): Normalized client ratings
- **Verification Bonus** (+20 points): Multi-sig verified auditors
- **Maximum Score**: 110 points

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

### Contract Data Structures

#### Auditor Profile
```clarity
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
```

#### Audit Record
```clarity
{
    auditor: principal,
    client: principal,
    project-name: (string-ascii 100),
    completion-status: (string-ascii 20),
    vulnerabilities-found: uint,
    audit-timestamp: uint,
    is-completed: bool
}
```

#### Vulnerability Finding
```clarity
{
    severity: (string-ascii 20),
    description: (string-ascii 500),
    is-accurate: bool,
    verified-by: (optional principal)
}
```

#### Client Feedback
```clarity
{
    rating: uint,
    comment: (string-ascii 500),
    timestamp: uint,
    feedback-by: principal
}
```

#### Verification Request
```clarity
{
    auditor: principal,
    requester: principal,
    signatures: (list 10 principal),
    signature-count: uint,
    is-approved: bool,
    timestamp: uint
}
```

### Error Codes

- `u100` - Owner only operation
- `u101` - Resource not found
- `u102` - Resource already exists
- `u103` - Unauthorized access
- `u104` - Invalid value provided
- `u105` - Insufficient signatures
- `u106` - Already signed
- `u107` - Invalid rating (must be 1-5)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd AuditorScore
```

2. Navigate to the contract directory:
```bash
cd AuditorScore_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests (if available):
```bash
clarinet test
```

5. Check the contract:
```bash
clarinet check
```

## Usage Examples

### Register as an Auditor

```clarity
(contract-call? .AuditorScore register-auditor)
```

### Create a New Audit

```clarity
(contract-call? .AuditorScore create-audit
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; client principal
    "DeFi Protocol Security Audit")                ;; project name
```

### Add Vulnerability Finding

```clarity
(contract-call? .AuditorScore add-vulnerability-finding
    u1                                    ;; audit-id
    u1                                    ;; finding-id
    "Critical"                            ;; severity
    "Reentrancy vulnerability in withdraw function")
```

### Complete an Audit

```clarity
(contract-call? .AuditorScore complete-audit
    u1    ;; audit-id
    u5)   ;; total vulnerabilities found
```

### Client Verifies Finding Accuracy

```clarity
(contract-call? .AuditorScore verify-finding-accuracy
    u1      ;; audit-id
    u1      ;; finding-id
    true)   ;; is-accurate
```

### Submit Client Feedback

```clarity
(contract-call? .AuditorScore submit-feedback
    u1                                           ;; audit-id
    u5                                           ;; rating (1-5)
    "Thorough audit with clear documentation")   ;; comment
```

### Request Credibility Verification

```clarity
(contract-call? .AuditorScore request-verification)
```

### Sign Verification Request (as Verifier)

```clarity
(contract-call? .AuditorScore sign-verification
    u1)  ;; verification-id
```

### Query Auditor Profile

```clarity
(contract-call? .AuditorScore get-auditor
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Get Completion Rate

```clarity
(contract-call? .AuditorScore get-completion-rate
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Get Accuracy Rate

```clarity
(contract-call? .AuditorScore get-accuracy-rate
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Get Average Feedback Rating

```clarity
(contract-call? .AuditorScore get-average-feedback
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Contract Functions Documentation

### Public Functions

#### Auditor Management

**`register-auditor`**
- Registers a new auditor profile
- Callable by: Anyone
- Initializes all metrics to zero
- Returns: `(ok true)` on success

#### Audit Operations

**`create-audit (client principal) (project-name (string-ascii 100))`**
- Creates a new audit engagement
- Callable by: Registered auditors
- Parameters:
  - `client`: Principal address of the client
  - `project-name`: Name of the project being audited
- Returns: `(ok audit-id)` with the new audit ID

**`complete-audit (audit-id uint) (vuln-count uint)`**
- Marks an audit as completed
- Callable by: Audit creator only
- Parameters:
  - `audit-id`: ID of the audit to complete
  - `vuln-count`: Total number of vulnerabilities found
- Updates completion metrics and reputation score
- Returns: `(ok true)` on success

**`add-vulnerability-finding (audit-id uint) (finding-id uint) (severity (string-ascii 20)) (description (string-ascii 500))`**
- Adds a vulnerability finding to an audit
- Callable by: Audit creator only
- Parameters:
  - `audit-id`: ID of the audit
  - `finding-id`: Unique ID for this finding
  - `severity`: Severity level (e.g., "Critical", "High", "Medium", "Low")
  - `description`: Detailed description of the vulnerability
- Returns: `(ok true)` on success

**`verify-finding-accuracy (audit-id uint) (finding-id uint) (is-accurate bool)`**
- Verifies the accuracy of a vulnerability finding
- Callable by: Client only
- Parameters:
  - `audit-id`: ID of the audit
  - `finding-id`: ID of the finding to verify
  - `is-accurate`: Whether the finding is accurate
- Updates accuracy metrics and reputation score
- Returns: `(ok true)` on success

**`submit-feedback (audit-id uint) (rating uint) (comment (string-ascii 500))`**
- Submits client feedback for a completed audit
- Callable by: Client only
- Parameters:
  - `audit-id`: ID of the completed audit
  - `rating`: Rating from 1-5 stars
  - `comment`: Written feedback (max 500 characters)
- Updates feedback metrics and reputation score
- Returns: `(ok true)` on success

#### Verification Management

**`add-verifier (verifier principal)`**
- Adds a trusted verifier
- Callable by: Contract owner only
- Parameters:
  - `verifier`: Principal to add as verifier
- Returns: `(ok true)` on success

**`remove-verifier (verifier principal)`**
- Removes a trusted verifier
- Callable by: Contract owner only
- Parameters:
  - `verifier`: Principal to remove as verifier
- Returns: `(ok true)` on success

**`request-verification`**
- Requests multi-sig credibility verification
- Callable by: Registered auditors
- Creates a new verification request
- Returns: `(ok verification-id)` with the new verification ID

**`sign-verification (verification-id uint)`**
- Signs a verification request
- Callable by: Trusted verifiers only
- Parameters:
  - `verification-id`: ID of the verification request
- Automatically approves when minimum signatures reached
- Returns: `(ok true)` on success

### Read-Only Functions

**`get-auditor (auditor principal)`**
- Retrieves auditor profile data
- Returns: `(ok (optional profile))` with auditor data

**`get-audit (audit-id uint)`**
- Retrieves audit details
- Returns: `(ok (optional audit))` with audit data

**`get-finding (audit-id uint) (finding-id uint)`**
- Retrieves vulnerability finding details
- Returns: `(ok (optional finding))` with finding data

**`get-feedback (audit-id uint)`**
- Retrieves client feedback for an audit
- Returns: `(ok (optional feedback))` with feedback data

**`get-verification-request (verification-id uint)`**
- Retrieves verification request details
- Returns: `(ok (optional request))` with verification data

**`is-verifier (verifier principal)`**
- Checks if a principal is a trusted verifier
- Returns: `(ok bool)` indicating verifier status

**`get-completion-rate (auditor principal)`**
- Calculates completion rate percentage
- Returns: `(ok uint)` with percentage (0-100)

**`get-accuracy-rate (auditor principal)`**
- Calculates accuracy rate percentage
- Returns: `(ok uint)` with percentage (0-100)

**`get-average-feedback (auditor principal)`**
- Calculates average feedback rating
- Returns: `(ok uint)` with average rating (0-5)

## Deployment Guide

### Local Deployment (Devnet)

1. Start the local devnet:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deployments apply --devnet
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

3. Verify deployment:
```bash
clarinet deployments status --testnet
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Update the contract configuration:
```toml
[contracts.AuditorScore]
path = 'contracts/AuditorScore.clar'
```

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

4. Verify the deployment on a Stacks explorer

### Post-Deployment Steps

1. Add initial trusted verifiers:
```clarity
(contract-call? .AuditorScore add-verifier '<verifier-principal>)
```

2. Verify contract owner:
```clarity
;; Contract owner is set to tx-sender at deployment
```

3. Monitor contract activity through Stacks explorer

## Security Notes

### Access Control

- **Contract Owner**: Only the deploying principal can add/remove verifiers
- **Auditors**: Only registered auditors can create audits and add findings
- **Clients**: Only the designated client for an audit can verify findings and submit feedback
- **Verifiers**: Only authorized verifiers can sign verification requests

### Data Integrity

- Audit records are immutable once created
- Completed audits cannot be modified
- Vulnerability findings are permanently recorded
- Reputation scores are automatically calculated to prevent manipulation
- Verification requires minimum 3 signatures to prevent single-point manipulation

### Best Practices

1. **Verifier Selection**: Choose reputable, independent entities as verifiers
2. **Client Verification**: Clients should verify findings promptly to maintain accurate reputation metrics
3. **Regular Monitoring**: Monitor contract activity for unusual patterns
4. **Access Management**: Regularly review and update the verifier list
5. **Data Validation**: Validate all input data before submitting transactions

### Known Limitations

- Maximum 10 signatures per verification request
- Project names limited to 100 ASCII characters
- Descriptions limited to 500 ASCII characters
- Ratings must be between 1-5
- One verification request per auditor (additional requests will fail)

### Audit Recommendations

Before using in production:
1. Conduct a professional security audit of the contract
2. Test all functions thoroughly on testnet
3. Verify reputation calculation accuracy
4. Test multi-signature verification workflow
5. Review all error handling scenarios
6. Validate gas costs for all operations

## Contributing

Contributions are welcome. Please ensure:
- Code follows Clarity best practices
- All functions include appropriate error handling
- Changes are tested on devnet and testnet
- Documentation is updated accordingly

## License

This project is provided as-is for educational and commercial use.

## Support

For issues, questions, or contributions, please open an issue in the project repository.
