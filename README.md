
A decentralized platform that connects students with tutors through a token-based rewards system. Tutors earn tokens by providing educational sessions, with compensation validated through student feedback and session completion verification.

## Overview

This smart contract manages a peer-to-peer tutoring marketplace where:

- **Tutors** register their expertise and set hourly rates
- **Students** book tutoring sessions and provide feedback
- **Token rewards** are distributed based on verified completion and quality ratings
- **Reputation system** tracks tutor performance through ratings and completed sessions
- **Session management** handles booking, completion, and dispute resolution

## Core Features

### Tutor Management
- Register as a tutor with subject expertise and hourly rate
- Update profile information and availability status
- Track total sessions completed and average rating
- Earn tokens based on session completion and student satisfaction

### Session Booking
- Students can browse available tutors and book sessions
- Sessions require upfront token deposit from students
- Duration-based pricing calculated automatically
- Session status tracking (pending, active, completed, disputed)

### Verification & Rewards
- Students confirm session completion and provide ratings (1-5 scale)
- Tokens released to tutors upon successful completion
- Bonus tokens awarded for high-quality sessions (4+ rating)
- Platform fee deducted from each completed session

### Reputation System
- Cumulative rating calculation for all tutors
- Total sessions completed counter
- Performance metrics visible to students
- Quality-based tutor ranking

## Contract Functions

### Administrative
- `initialize`: Set up contract with platform wallet
- `update-platform-fee`: Modify the platform fee percentage
- `update-bonus-threshold`: Adjust minimum rating for bonus rewards

### Tutor Operations
- `register-tutor`: Create tutor profile with subjects and rate
- `update-tutor-rate`: Change hourly rate
- `update-tutor-status`: Toggle availability
- `withdraw-earnings`: Transfer earned tokens to wallet

### Student Operations
- `book-session`: Reserve tutoring session with token deposit
- `confirm-completion`: Verify session completion and provide rating
- `cancel-session`: Cancel pending session and receive refund
- `file-dispute`: Report issues with session quality

### Query Functions
- `get-tutor`: Retrieve tutor profile information
- `get-session`: Fetch session details
- `get-tutor-earnings`: Check tutor's available balance
- `get-platform-stats`: View total sessions and volume

## Token Economics

- Students deposit tokens when booking sessions
- Tokens held in escrow until session completion
- Platform fee (default 5%) deducted from payments
- Bonus tokens (10% extra) for ratings ≥ 4.0
- Tutors can withdraw earnings at any time

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing

### Installation

```bash
# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Development

```bash
# Verify contract
clarinet check

# Open Clarinet console
clarinet console

# Deploy to testnet
clarinet deploy
```

## Technical Details

### Data Structures

**Tutor Profile**
- Principal address
- Subjects (string)
- Hourly rate (uint)
- Active status (bool)
- Total sessions (uint)
- Average rating (uint)
- Total earnings (uint)

**Session Record**
- Session ID (uint)
- Student principal
- Tutor principal
- Duration (uint)
- Total cost (uint)
- Status (string-ascii)
- Rating (optional uint)
- Timestamp (uint)

### Error Codes
- `u100`: Unauthorized access
- `u101`: Tutor not found
- `u102`: Session not found
- `u103`: Invalid parameters
- `u104`: Insufficient balance
- `u105`: Invalid status transition
- `u106`: Rating out of range

## Security Considerations

- Only students can book and rate sessions
- Only tutors can update their profiles
- Sessions must be completed before rating
- Token transfers are atomic
- Dispute mechanism for conflict resolution

## License

MIT License
