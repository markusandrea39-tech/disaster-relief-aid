
A blockchain-based platform for transparent and automated disbursement of emergency aid to verified disaster victims using tokenized relief funds.

## Overview

This smart contract system manages the entire lifecycle of disaster relief operations, from fund collection to aid distribution. It ensures transparency, accountability, and efficient delivery of emergency assistance to those who need it most.

## Core Features

### Disaster Event Management
- Register and track multiple disaster events with detailed metadata
- Event lifecycle management (Active, Suspended, Completed)
- Geographic and temporal tracking of disasters

### Victim Verification
- Multi-level verification system for aid recipients
- Verification authority management
- Unique victim registration per disaster event
- Anti-fraud mechanisms to prevent duplicate claims

### Aid Distribution
- Automated tokenized aid disbursement
- Configurable aid amounts per victim category
- Real-time tracking of distribution progress
- Transparent fund allocation and usage

### Fund Management
- Donor contribution tracking with full transparency
- Fund allocation per disaster event
- Real-time balance monitoring
- Complete audit trail of all transactions

### Verification Authority System
- Authorized verifier registration by administrators
- Role-based access control for verification operations
- Verifier activity tracking and accountability

## Technical Architecture

### Data Structures

**Disaster Events**: Comprehensive disaster records including location, severity, date, status, and financial tracking

**Victims**: Verified recipient records with personal details, verification status, and aid disbursement tracking

**Verifiers**: Authorized personnel who can verify victim identities and eligibility

**Donations**: Complete donor contribution records with timestamps and allocations

### Key Functions

**Administrative**: Disaster registration, verifier authorization, event status management

**Verification**: Victim registration and verification workflows

**Distribution**: Automated aid calculation and disbursement

**Funding**: Donation processing and fund allocation

**Reporting**: Comprehensive statistics and analytics queries

## Security Features

- Owner-only administrative functions
- Verification authority controls
- Double-claim prevention
- Immutable audit trails
- Balance verification before disbursements

## Use Cases

1. Natural disaster emergency response
2. Humanitarian crisis aid coordination
3. Emergency relief fund management
4. Transparent charitable giving
5. Government aid program administration

## Contract Constants

- Maximum disasters tracked: 1000 events
- Maximum victims per disaster: 10000 recipients
- Maximum verifiers: 100 authorized personnel
- Maximum donations: 5000 tracked contributions

## Getting Started

1. Deploy the contract to the Stacks blockchain
2. Register authorized verifiers
3. Create disaster event records
4. Accept donations and allocate funds
5. Begin victim verification process
6. Distribute aid to verified recipients
7. Monitor and report on distribution progress

## Deployment

```bash
clarinet check
clarinet test
clarinet deploy
```

## Testing

Run comprehensive test suite:

```bash
clarinet test
```

## License

MIT License - Open source for humanitarian purposes
