# LightFix - Streetlight Repair Tracker 🗂️

A decentralized smart contract system for managing and tracking streetlight maintenance logs on the Stacks blockchain.

## Overview

LightFix is a transparent, immutable streetlight repair tracking system that enables municipalities and maintenance crews to record, verify, and monitor streetlight repair activities. Built on the Stacks blockchain using Clarity smart contracts, it provides accountability and transparency in public infrastructure maintenance.

## Features

### 🔧 Repair Management
- Log new streetlight repair requests with detailed information
- Track repair status progression from reported to completed
- Maintain comprehensive repair history for each streetlight
- Support for different repair types and priority levels

### 👷 Contractor Management
- Verify and manage authorized maintenance contractors
- Track contractor performance and repair history
- Assign specific repairs to qualified contractors
- Monitor contractor workload and availability

### 📊 Transparency & Accountability
- Immutable repair logs stored on blockchain
- Public verification of maintenance activities
- Cost tracking and budget management
- Performance metrics and reporting

### 🚦 Streetlight Registry
- Unique identification system for each streetlight
- Geographic location tracking
- Installation date and specifications
- Maintenance history and status

## Architecture

The system consists of two main smart contracts:

1. **Streetlight Registry Contract** (`streetlight-registry.clar`)
   - Manages streetlight inventory and basic information
   - Handles location data and installation records
   - Tracks basic status and specifications

2. **Repair Tracker Contract** (`repair-tracker.clar`)
   - Manages repair requests and work orders
   - Tracks contractor assignments and completions
   - Handles cost tracking and payment records
   - Maintains repair history and status updates

## Smart Contract Functions

### Streetlight Registry
- `register-streetlight`: Add new streetlight to the system
- `get-streetlight-info`: Retrieve streetlight details
- `update-streetlight-status`: Modify streetlight operational status
- `get-streetlights-by-location`: Query streetlights in specific areas

### Repair Tracker
- `create-repair-request`: Log new repair needs
- `assign-contractor`: Assign authorized contractor to repair
- `update-repair-status`: Progress repair through workflow states
- `complete-repair`: Mark repair as finished with details
- `get-repair-history`: Retrieve all repairs for a streetlight
- `get-contractor-workload`: View contractor's active repairs

## Usage

### For Municipality Administrators
1. Register streetlights in the system with location and specification data
2. Monitor repair requests and assign to qualified contractors
3. Track repair progress and completion rates
4. Generate reports on maintenance activities and costs

### For Maintenance Contractors
1. View assigned repair tasks and priorities
2. Update repair status as work progresses
3. Submit completion reports with documentation
4. Track work history and performance metrics

### For Citizens
1. View public repair status of streetlights in their area
2. Report new issues requiring maintenance attention
3. Monitor response times and completion rates
4. Access transparency reports on maintenance spending

## Development

### Prerequisites
- Clarinet CLI installed
- Node.js and npm for testing
- Stacks blockchain development environment

### Setup
```bash
# Clone the repository
git clone <repository-url>
cd lightfix

# Install dependencies
npm install

# Run contract syntax check
clarinet check

# Run tests
npm test
```

### Testing
The project includes comprehensive test suites for both contracts:
- Unit tests for individual functions
- Integration tests for cross-contract interactions
- Edge case testing for error conditions
- Performance testing for gas optimization

## Deployment

### Testnet Deployment
```bash
# Deploy to Stacks testnet
clarinet deploy --testnet
```

### Mainnet Deployment
```bash
# Deploy to Stacks mainnet
clarinet deploy --mainnet
```

## Security

- All functions include proper input validation
- Access controls prevent unauthorized modifications
- Cost tracking prevents budget overruns
- Immutable logs ensure data integrity

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make changes and add tests
4. Run `clarinet check` to verify syntax
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions, issues, or feature requests, please open an issue on GitHub or contact the development team.

---

Built with ❤️ using Clarity and the Stacks blockchain for transparent public infrastructure management.
