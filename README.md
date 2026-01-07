A blockchain-based payment infrastructure designed specifically for non-profit organizations managing volunteer compensation, operational stipends, and expense reimbursements through transparent smart contract automation.

## Overview

This system provides NGOs with a decentralized payroll solution that handles recurring volunteer payments, one-time stipends, and reimbursement claims. Built on Stacks blockchain using Clarity smart contracts, it ensures transparent, auditable, and automated compensation workflows.

## Core Features

### Volunteer Management
- Register volunteers with unique identifiers and payment addresses
- Track volunteer status (active, inactive, suspended)
- Maintain volunteer payment history and total earnings
- Support multiple compensation tiers

### Payment Automation
- Schedule recurring monthly stipends for active volunteers
- Process one-time bonus payments
- Handle bulk payment distributions
- Automatic payment status tracking

### Reimbursement Processing
- Submit expense claims with descriptions and amounts
- Multi-level approval workflow (pending → approved → paid)
- Reject claims with documented reasons
- Track all reimbursement history

### Treasury Management
- Deposit funds into organization treasury
- Monitor available balance
- Track total disbursements
- Emergency withdrawal capabilities for administrators

### Administrative Controls
- Role-based access (owner/admin privileges)
- Pause/unpause system operations
- Modify volunteer compensation rates
- Approve or reject reimbursement requests

## Contract Architecture

### Data Structures

**Volunteers**: Stores volunteer profiles including wallet addresses, compensation tier, activity status, total received amount, and last payment timestamp.

**Reimbursements**: Tracks all expense claims with submission details, amounts, approval status, and processing information.

**Payment Records**: Historical log of all payments made to volunteers.

**Treasury**: Maintains organization's available funds and total payout metrics.

## How It Works

### Registration Flow
1. Administrator registers new volunteers with assigned compensation tiers
2. Volunteer profiles stored on-chain with immutable records
3. Payment addresses verified and activated

### Payment Cycle
1. Monthly payment window opens
2. Administrator processes recurring stipends for active volunteers
3. System verifies sufficient treasury balance
4. Payments distributed and recorded on-chain
5. Volunteer records updated with new totals

### Reimbursement Workflow
1. Volunteer submits expense claim with description
2. Claim enters pending status
3. Administrator reviews and approves/rejects
4. Approved claims paid from treasury
5. All actions logged for audit trail

## Security Features

- Owner-only administrative functions
- Contract pause mechanism for emergencies
- Double-payment prevention (30-day minimum intervals)
- Balance verification before disbursements
- Immutable payment history

## Usage

### For Administrators
- Deploy contract and fund treasury
- Register volunteers with appropriate tiers
- Process monthly payment cycles
- Review and approve reimbursement claims
- Monitor treasury balance

### For Volunteers
- Submit reimbursement requests when needed
- Track payment history
- View current compensation tier
- Check claim statuses

## Technical Specifications

- **Language**: Clarity
- **Blockchain**: Stacks
- **Token**: STX (Stacks tokens)
- **Minimum Payment Interval**: 30 days
- **Compensation Tiers**: 5 levels (1-5)

## Benefits

- **Transparency**: All transactions recorded on-chain
- **Automation**: Reduced manual processing overhead
- **Security**: Smart contract enforced rules
- **Auditability**: Complete payment history accessible
- **Cost-Effective**: Lower operational costs than traditional payroll

## License

MIT License - Open source for NGO community
