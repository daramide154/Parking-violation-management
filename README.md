# Parking Violation Management System

A comprehensive municipal enforcement platform built on the Stacks blockchain for managing parking tickets, payment processing, appeals, and vehicle boot coordination.

## Overview

The Parking Violation Management System provides a transparent, immutable, and efficient solution for municipalities to manage parking enforcement operations. The platform leverages blockchain technology to ensure accountability, reduce fraud, and streamline the citation-to-payment workflow.

## Features

### Core Functionality

- **Citation Issuance**: Digital issuance of parking violations with detailed location and offense data
- **Payment Processing**: Secure payment tracking with multiple payment method support
- **Appeals Management**: Structured appeals process with evidence submission and review workflow
- **Vehicle Boot Coordination**: Boot placement and removal tracking for repeat offenders
- **Outstanding Fines Tracking**: Real-time monitoring of unpaid violations and collection status

## Smart Contracts

### violation-manager

The core contract manages all parking violation operations including:

- Creating and tracking parking citations
- Processing payments and partial payments
- Managing the appeals lifecycle
- Coordinating vehicle boot operations
- Tracking violation history per vehicle
- Generating fine escalation for overdue violations

## Technical Architecture

### Data Structures

- **Violations**: Immutable citation records with offense details
- **Payment Records**: Complete payment transaction history
- **Appeals**: Structured appeal workflow with status tracking
- **Boot Records**: Vehicle immobilization coordination data
- **Vehicle History**: Aggregate violation data per license plate

### Access Control

- **Enforcement Officers**: Citation issuance and boot coordination
- **Payment Processors**: Payment verification and recording
- **Appeals Officers**: Appeal review and decision authority
- **System Administrators**: Configuration and access management

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Node.js and npm (for testing)

### Installation

```bash
# Clone the repository
git clone https://github.com/daramide154/Parking-violation-management.git

# Navigate to project directory
cd Parking-violation-management

# Run contract checks
clarinet check

# Run tests
npm test
```

### Development

```bash
# Create a new contract
clarinet contract new <contract-name>

# Check contract syntax
clarinet check

# Run the test suite
clarinet test
```

## Usage Examples

### Issue a Citation

```clarity
(contract-call? .violation-manager issue-citation
  "ABC123"           ;; license plate
  "Fire hydrant violation"  ;; offense description
  u10000000          ;; fine amount (in micro-STX)
  "Main St & 5th Ave" ;; location
)
```

### Process Payment

```clarity
(contract-call? .violation-manager process-payment
  u1                 ;; citation ID
  u10000000          ;; payment amount
  "credit-card"      ;; payment method
)
```

### Submit Appeal

```clarity
(contract-call? .violation-manager submit-appeal
  u1                 ;; citation ID
  "Vehicle was legally parked with valid permit" ;; reason
  "https://evidence.url/photo.jpg"  ;; evidence URL
)
```

## Security Considerations

- All payments are recorded on-chain for complete audit trail
- Appeals process includes multiple verification steps
- Boot coordination requires multi-signature authorization
- Fine escalation follows predefined municipality rules

## Compliance

This system is designed to comply with:

- Municipal parking enforcement regulations
- Payment Card Industry (PCI) standards
- State and local privacy laws
- Accessibility requirements for appeals process

## Contributing

Contributions are welcome! Please ensure:

1. All contracts pass `clarinet check`
2. Test coverage for new features
3. Documentation updates for API changes
4. Follow existing code style and patterns

## Testing

```bash
# Run all tests
npm test

# Run specific test file
npm test -- violation-manager.test.ts

# Run with coverage
npm run test:coverage
```

## License

MIT License - See LICENSE file for details

## Support

For issues, questions, or contributions:

- GitHub Issues: [Project Issues](https://github.com/daramide154/Parking-violation-management/issues)
- Documentation: [Wiki](https://github.com/daramide154/Parking-violation-management/wiki)

## Roadmap

- [ ] Mobile app integration for field officers
- [ ] Automated payment plan system
- [ ] Integration with DMV databases
- [ ] Multi-language support for notices
- [ ] Real-time boot dispatch optimization
- [ ] Analytics dashboard for enforcement patterns

## Acknowledgments

Built with Clarity smart contracts on the Stacks blockchain, enabling transparent and efficient municipal parking enforcement operations.
