# EcoProject

EcoProject is a decentralized environmental democracy platform built on the Stacks blockchain that enables communities to propose, vote on, and fund environmental conservation projects using smart contracts written in Clarity.

## Overview

The platform facilitates democratic decision-making for environmental initiatives by allowing users to:
- Submit proposals for environmental projects
- Vote on proposals using STX-weighted voting
- Fund approved projects through community contributions
- Track project progress and fund distribution

## Features

- **Democratic Proposal System**: Create detailed environmental project proposals with funding goals and categories
- **STX-Weighted Voting**: Vote on proposals with STX commitment, giving more weight to larger stakeholders
- **Secure Funding Management**: Automated fund collection and distribution with built-in platform fees
- **Multiple Project Categories**: Support for reforestation, cleanup, renewable energy, conservation, and other environmental initiatives
- **Transparency**: All proposals, votes, and funding are recorded on the blockchain
- **Anti-Fraud Protection**: Prevents double voting and ensures proper fund allocation
- **Time-Based Governance**: Configurable voting periods and funding deadlines

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity v2
- **Epoch**: 2.5
- **Minimum Funding Goal**: 1 STX (1,000,000 microSTX)
- **Voting Period**: 1,008 blocks (~1 week with 10-minute blocks)
- **Platform Fee**: 2.5% of total funding
- **Maximum Title Length**: 100 ASCII characters
- **Maximum Description Length**: 500 ASCII characters
- **Maximum Category Length**: 50 ASCII characters

## Installation

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) - Stacks smart contract development tool
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks CLI](https://docs.hiro.so/get-started/stacks-cli) for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd EcoProject
```

2. Install dependencies:
```bash
cd EcoProject_contract
npm install
```

3. Run Clarinet console:
```bash
clarinet console
```

## Usage Examples

### Creating a Proposal

```clarity
(contract-call? .EcoProject create-proposal
  "Ocean Cleanup Initiative"
  "Remove plastic waste from coastal areas using innovative technology"
  u10000000
  "cleanup")
```

### Voting on a Proposal

```clarity
(contract-call? .EcoProject vote-on-proposal
  u1          ;; proposal-id
  true        ;; vote (true = for, false = against)
  u5000000)   ;; STX amount (5 STX)
```

### Funding a Proposal

```clarity
(contract-call? .EcoProject fund-proposal
  u1          ;; proposal-id
  u2000000)   ;; funding amount (2 STX)
```

### Releasing Funds (Proposer Only)

```clarity
(contract-call? .EcoProject release-funds u1)
```

## Contract Functions

### Public Functions

#### `create-proposal`
Creates a new environmental project proposal.
- **Parameters**: title, description, funding-goal, category
- **Returns**: Proposal ID
- **Requirements**: Funding goal must be at least 1 STX

#### `vote-on-proposal`
Vote on an active proposal with STX commitment.
- **Parameters**: proposal-id, vote (boolean), stx-amount
- **Returns**: Success confirmation
- **Requirements**: Voting period must be active, no previous vote from user

#### `fund-proposal`
Contribute STX to a proposal that has won the vote.
- **Parameters**: proposal-id, amount
- **Returns**: Funding status
- **Requirements**: Proposal must have majority support, within funding deadline

#### `release-funds`
Release collected funds to proposal creator (proposer only).
- **Parameters**: proposal-id
- **Returns**: Payout amount (minus platform fee)
- **Requirements**: Proposal must be fully funded, caller must be proposer

#### `reject-proposal`
Emergency rejection function (contract owner only).
- **Parameters**: proposal-id
- **Returns**: Success confirmation
- **Requirements**: Caller must be contract owner

### Read-Only Functions

#### `get-proposal`
Retrieve complete proposal details.

#### `get-user-vote`
Check a user's vote on a specific proposal.

#### `get-user-contribution`
View a user's funding contribution to a proposal.

#### `get-current-proposal-id`
Get the next available proposal ID.

#### `is-voting-open`
Check if voting is still active for a proposal.

#### `get-vote-results`
View voting results including total votes and winner.

#### `get-funding-progress`
Check funding progress including percentage completion.

#### `get-platform-fee-rate`
View current platform fee rate.

## Proposal Lifecycle

1. **Creation**: User creates proposal with title, description, funding goal, and category
2. **Voting**: Community votes with STX commitment during voting period (1 week)
3. **Funding**: If proposal wins majority vote, funding phase begins
4. **Completion**: When funding goal is reached, proposer can release funds
5. **Distribution**: Funds are transferred to proposer minus platform fee

## Proposal Status Types

- **active**: Proposal is open for voting or funding
- **funded**: Proposal has reached its funding goal
- **rejected**: Proposal was rejected by contract owner
- **completed**: Funds have been released to proposer

## Security Features

- **Access Control**: Only proposers can release their proposal funds
- **Vote Prevention**: Users cannot vote twice on the same proposal
- **Fund Protection**: STX funds are held securely in contract until release
- **Time Limits**: Voting and funding periods prevent indefinite proposals
- **Emergency Controls**: Contract owner can reject malicious proposals

## Deployment Guide

### Local Development

1. Start Clarinet development environment:
```bash
clarinet console
```

2. Deploy contract:
```clarity
::deploy_contracts
```

3. Test functions:
```clarity
(contract-call? .EcoProject get-current-proposal-id)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Security Notes

- **Platform Fee**: 2.5% fee is deducted from all successful proposals
- **Minimum Funding**: Projects must request at least 1 STX to prevent spam
- **Voting Weight**: STX amounts determine voting power, not just vote count
- **Fund Recovery**: No mechanism for fund recovery once released - ensure proposal legitimacy
- **Owner Privileges**: Contract owner can reject proposals but cannot access funds
- **Time Constraints**: Respect voting and funding deadlines to participate

## Error Codes

- `u100`: Unauthorized access
- `u101`: Proposal not found
- `u102`: Resource already exists
- `u103`: Insufficient funds
- `u104`: Voting period closed
- `u105`: Voting period still open
- `u106`: User already voted
- `u107`: Invalid amount provided

## Contributing

This is a smart contract project focused on environmental conservation funding. When contributing:

1. Test all changes thoroughly using Clarinet
2. Follow Clarity best practices for security
3. Ensure backward compatibility with existing proposals
4. Document any new functions or changes

## License

Please refer to the project license file for usage terms and conditions.