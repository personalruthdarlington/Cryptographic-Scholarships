# Decentralized Academic Merit Awards Platform

## Overview

This smart contract implements a transparent, blockchain-based scholarship distribution system that enables merit-based academic funding through verifiable competency certification. The platform connects scholarship program administrators, authorized skill evaluators, and student applicants in a trustless environment where all transactions and certifications are immutably recorded.

## Core Features

### Program Management
- Create scholarship programs with specific eligibility requirements
- Define award amounts, recipient capacity, and application deadlines
- Specify required competencies and minimum mastery levels
- Track funded recipients and manage program lifecycle

### Competency Framework
- Define standardized skills and competencies with validation criteria
- Maintain a catalog of verifiable academic and professional skills
- Enable flexible competency-based eligibility requirements

### Certification System
- Authorize evaluators for specific competency domains
- Record student skill certifications with proficiency levels
- Link certifications to verifiable evidence through cryptographic hashes
- Track certification timestamps and certifying authorities

### Application Processing
- Submit applications with competency claims and supporting evidence
- Validate eligibility against program requirements
- Prevent duplicate applications and enforce deadlines
- Track application status throughout the review process

### Award Distribution
- Distribute scholarships to eligible recipients
- Enforce capacity limits and prevent duplicate funding
- Record award details and payment status
- Support payment finalization with transaction references

## Architecture

### Data Structures

**Funding Programs**
- Unique identifier
- Program title and description
- Award value and recipient capacity
- Application deadline
- Required competencies list
- Minimum mastery level threshold
- Active status flag

**Competency Catalog**
- Unique identifier
- Competency name and description
- Validation criteria
- Active status

**Student Certifications**
- Student address and competency identifier
- Mastery level rating
- Certification timestamp
- Certifying evaluator
- Evidence hash

**Applications**
- Applicant address and program identifier
- Submission timestamp
- Application status
- Competency list and evidence hashes

**Award Records**
- Recipient address and program identifier
- Award timestamp and amount
- Payment finalization status
- Transaction reference

## Key Functions

### Administrative Functions

**create-program**
```clarity
(create-program title description award-amount max-recipients deadline required-competencies mastery-threshold)
```
Creates a new scholarship program with specified eligibility criteria. Only platform administrators can create programs.

**define-competency**
```clarity
(define-competency name description validation-criteria)
```
Adds a new competency to the platform catalog. Restricted to platform administrators.

**authorize-evaluator**
```clarity
(authorize-evaluator evaluator-address competency-id)
```
Grants an evaluator permission to certify students for a specific competency. Administrator-only function.

**close-program**
```clarity
(close-program program-id)
```
Deactivates a program to prevent new applications. Can be called by program creator or platform administrator.

### Evaluator Functions

**certify-student**
```clarity
(certify-student student-address competency-id mastery-level evidence-hash)
```
Records a student's competency certification with proficiency level and supporting evidence. Only authorized evaluators can certify for their designated competencies.

### Student Functions

**apply-for-program**
```clarity
(apply-for-program program-id competency-ids evidence-hashes)
```
Submits a scholarship application with claimed competencies and supporting evidence. Automatically validates eligibility requirements.

### Award Functions

**award-scholarship**
```clarity
(award-scholarship recipient-address program-id)
```
Grants a scholarship award to an eligible applicant. Updates application status, creates award record, and increments funded count.

**finalize-payment**
```clarity
(finalize-payment recipient-address program-id transaction-reference)
```
Records payment completion with an external transaction reference for audit purposes.

## Read-Only Functions

- **get-program-info**: Retrieve complete program details
- **get-competency-info**: Fetch competency definition
- **get-certification-record**: View student certification details
- **get-application-record**: Access application submission data
- **get-award-record**: Check award distribution details
- **is-authorized-evaluator**: Verify evaluator permissions
- **check-eligibility**: Validate if applicant meets program requirements
- **get-program-id-counter**: Get current program ID value
- **get-competency-id-counter**: Get current competency ID value

## Error Codes

### Access Control
- `ERR-UNAUTHORIZED-ACCESS (u100)`: Caller lacks required permissions
- `ERR-VERIFIER-NOT-PERMITTED (u112)`: Evaluator not authorized for competency

### Data Validation
- `ERR-INVALID-INPUT-DATA (u106)`: Invalid parameter format or value

### Data Retrieval
- `ERR-PROGRAM-NOT-FOUND (u101)`: Program ID does not exist
- `ERR-COMPETENCY-NOT-FOUND (u102)`: Competency ID does not exist
- `ERR-SUBMISSION-NOT-FOUND (u105)`: Application record not found

### Operational Constraints
- `ERR-PROGRAM-CLOSED (u107)`: Program no longer accepting applications
- `ERR-APPLICATION-PERIOD-ENDED (u110)`: Submission deadline has passed
- `ERR-AWARD-CAPACITY-REACHED (u103)`: All scholarship slots filled

### Application Processing
- `ERR-DUPLICATE-APPLICATION (u104)`: Student has already applied
- `ERR-RECIPIENT-ALREADY-FUNDED (u108)`: Student already received award
- `ERR-COMPETENCY-UNVERIFIED (u109)`: Required certification missing
- `ERR-ELIGIBILITY-CRITERIA-FAILED (u111)`: Does not meet requirements

## Security Features

### Access Control
- Platform administrator role for system-wide operations
- Program creator permissions for program-specific management
- Competency-specific evaluator authorization
- Principal validation to prevent zero-address operations

### Integrity Checks
- Duplicate application prevention
- Double-funding protection
- Capacity limit enforcement
- Deadline validation
- Active status verification

### Transparency
- Immutable certification records
- Publicly verifiable eligibility checks
- Traceable award distribution
- Evidence linking through cryptographic hashes

## Usage Workflow

1. **Setup Phase**
   - Platform administrator defines competencies in the catalog
   - Administrator authorizes evaluators for specific competencies
   - Program creators establish scholarship programs with requirements

2. **Certification Phase**
   - Evaluators assess and certify student competencies
   - Certifications recorded with mastery levels and evidence hashes
   - Students accumulate verified skill credentials

3. **Application Phase**
   - Students submit applications to eligible programs
   - System validates certifications against program requirements
   - Applications tracked with status indicators

4. **Award Phase**
   - Program administrators review eligible applications
   - Scholarships awarded to qualified recipients
   - Payment completion recorded with transaction references

## Design Principles

### Merit-Based Distribution
All award decisions based on verifiable competency certifications rather than subjective criteria or opaque selection processes.

### Decentralization
No central authority controls all aspects; roles distributed among platform administrators, program creators, and authorized evaluators.

### Transparency
All program requirements, certifications, and awards publicly verifiable on the blockchain.

### Immutability
Certification records and award distributions cannot be retroactively altered, ensuring audit trail integrity.

### Scalability
Support for multiple concurrent programs, numerous competencies, and distributed evaluator networks.

## Limitations and Considerations

- Competency lists limited to 10 items per program
- Evidence hash lists limited to 10 items per application
- Text fields have maximum length constraints
- No built-in fund transfer mechanism (payment tracking only)
- Evaluator authorization must be granted before certification
- Applications cannot be withdrawn once submitted
- Programs cannot be reactivated once closed