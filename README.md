# GovCore

A comprehensive DAO governance stack for protocol evolution on the Stacks blockchain. GovCore provides a fully-featured governance system with token-weighted voting, proposal management, time-locked execution, and configurable governance parameters.

## Overview

GovCore is a Clarity smart contract that enables decentralized autonomous organization (DAO) governance for blockchain protocols. It implements a complete voting system where token holders can create proposals, cast votes, and execute decisions through a secure, time-locked process.

## Features

- **Proposal Creation**: Token holders can create governance proposals with titles and descriptions
- **Token-Weighted Voting**: Voting power is proportional to token holdings
- **Vote Delegation**: Users can delegate their voting power to trusted representatives
- **Quorum Requirements**: Proposals must meet minimum participation thresholds
- **Approval Thresholds**: Configurable percentage of yes votes required for passage
- **Time-Locked Execution**: Mandatory delay between proposal passage and execution
- **Configurable Parameters**: Governance can adjust voting periods, thresholds, and timelocks
- **Proposal Status Tracking**: Real-time status updates including active, concluded, and executed states
- **Vote History**: Complete record of all votes cast by each participant
- **Protection Mechanisms**: Prevents double voting, premature execution, and unauthorized access

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

### Governance Parameters

| Parameter | Default Value | Description |
|-----------|---------------|-------------|
| Voting Period | 1,440 blocks | ~10 days (assuming 10-minute blocks) |
| Timelock Period | 144 blocks | ~1 day delay after proposal passes |
| Quorum Threshold | 20% | Minimum participation required (2000/10000) |
| Approval Threshold | 51% | Percentage of yes votes needed (5100/10000) |

### Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-PROPOSAL-NOT-FOUND | Proposal ID does not exist |
| u102 | ERR-PROPOSAL-ALREADY-EXECUTED | Proposal has already been executed |
| u103 | ERR-PROPOSAL-ALREADY-CONCLUDED | Proposal voting has concluded |
| u104 | ERR-VOTING-PERIOD-ENDED | Voting period has expired |
| u105 | ERR-VOTING-PERIOD-NOT-ENDED | Voting period still active |
| u106 | ERR-ALREADY-VOTED | Voter has already cast a vote |
| u107 | ERR-INVALID-VOTE | Vote parameters are invalid |
| u108 | ERR-QUORUM-NOT-MET | Insufficient participation |
| u109 | ERR-PROPOSAL-REJECTED | Proposal did not pass |
| u110 | ERR-TIMELOCK-NOT-MET | Timelock period not elapsed |
| u111 | ERR-INVALID-PARAMETER | Parameter value is invalid |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) (for testnet/mainnet deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd GovCore
```

2. Navigate to the contract directory:
```bash
cd GovCore_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### 1. Register as a Voter

Before participating in governance, users must register their voting power:

```clarity
(contract-call? .GovCore register-voter u10000)
```

### 2. Create a Proposal

Token holders can create governance proposals:

```clarity
(contract-call? .GovCore create-proposal
    "Increase voting period"
    u"Proposal to extend the voting period from 10 days to 14 days to allow more community participation")
```

### 3. Cast a Vote

Vote on an active proposal (true for yes, false for no):

```clarity
;; Vote YES on proposal #1
(contract-call? .GovCore vote u1 true)

;; Vote NO on proposal #2
(contract-call? .GovCore vote u2 false)
```

### 4. Delegate Voting Power

Delegate your voting power to another address:

```clarity
(contract-call? .GovCore delegate-vote 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### 5. Conclude a Proposal

After the voting period ends, conclude the proposal:

```clarity
(contract-call? .GovCore conclude-proposal u1)
```

### 6. Execute a Passed Proposal

After the timelock period, execute the proposal:

```clarity
(contract-call? .GovCore execute-proposal u1)
```

### 7. Query Proposal Details

Read proposal information:

```clarity
;; Get full proposal details
(contract-call? .GovCore get-proposal u1)

;; Get proposal status
(contract-call? .GovCore get-proposal-status u1)

;; Check if proposal passed
(contract-call? .GovCore is-proposal-passed u1)

;; Check quorum status
(contract-call? .GovCore has-met-quorum u1)
```

### 8. Check Voting Power

Query voting power and delegation:

```clarity
;; Get your voting power
(contract-call? .GovCore get-voting-power tx-sender)

;; Check delegation status
(contract-call? .GovCore get-delegate tx-sender)
```

### 9. View Governance Parameters

Check current governance configuration:

```clarity
(contract-call? .GovCore get-governance-parameters)
```

## Contract Functions Documentation

### Public Functions

#### `register-voter (amount uint)`
Registers a voter with specified voting power. In production, this would integrate with a token contract.
- **Parameters**: `amount` - voting power to register
- **Returns**: `(ok true)` on success
- **Errors**: `ERR-INVALID-PARAMETER` if amount is zero

#### `create-proposal (title (string-ascii 256)) (description (string-utf8 1024))`
Creates a new governance proposal.
- **Parameters**:
  - `title` - proposal title (max 256 ASCII characters)
  - `description` - proposal description (max 1024 UTF-8 characters)
- **Returns**: `(ok proposal-id)` with the new proposal ID
- **Errors**: `ERR-NOT-AUTHORIZED` if caller has no voting power

#### `vote (proposal-id uint) (support bool)`
Casts a vote on an active proposal.
- **Parameters**:
  - `proposal-id` - ID of the proposal to vote on
  - `support` - true for yes, false for no
- **Returns**: `(ok true)` on success
- **Errors**:
  - `ERR-PROPOSAL-NOT-FOUND`
  - `ERR-NOT-AUTHORIZED`
  - `ERR-VOTING-PERIOD-ENDED`
  - `ERR-ALREADY-VOTED`
  - `ERR-PROPOSAL-ALREADY-CONCLUDED`

#### `conclude-proposal (proposal-id uint)`
Concludes voting period and determines if proposal passed.
- **Parameters**: `proposal-id` - ID of the proposal
- **Returns**: `(ok true)` on success
- **Errors**:
  - `ERR-PROPOSAL-NOT-FOUND`
  - `ERR-VOTING-PERIOD-NOT-ENDED`
  - `ERR-PROPOSAL-ALREADY-CONCLUDED`

#### `execute-proposal (proposal-id uint)`
Executes a passed proposal after timelock period.
- **Parameters**: `proposal-id` - ID of the proposal
- **Returns**: `(ok true)` on success
- **Errors**:
  - `ERR-PROPOSAL-NOT-FOUND`
  - `ERR-PROPOSAL-ALREADY-EXECUTED`
  - `ERR-PROPOSAL-REJECTED`
  - `ERR-TIMELOCK-NOT-MET`

#### `delegate-vote (delegate principal)`
Delegates voting power to another address.
- **Parameters**: `delegate` - address to delegate to
- **Returns**: `(ok true)` on success
- **Errors**: `ERR-NOT-AUTHORIZED`

#### `undelegate-vote ()`
Removes vote delegation.
- **Returns**: `(ok true)` on success

#### `update-voting-period (new-period uint)`
Updates the voting period (contract owner only).
- **Parameters**: `new-period` - new voting period in blocks
- **Returns**: `(ok true)` on success
- **Errors**: `ERR-NOT-AUTHORIZED`, `ERR-INVALID-PARAMETER`

#### `update-timelock-period (new-period uint)`
Updates the timelock period (contract owner only).
- **Parameters**: `new-period` - new timelock period in blocks
- **Returns**: `(ok true)` on success
- **Errors**: `ERR-NOT-AUTHORIZED`, `ERR-INVALID-PARAMETER`

#### `update-quorum-threshold (new-threshold uint)`
Updates the quorum threshold (contract owner only).
- **Parameters**: `new-threshold` - new threshold (0-10000 scale)
- **Returns**: `(ok true)` on success
- **Errors**: `ERR-NOT-AUTHORIZED`, `ERR-INVALID-PARAMETER`

#### `update-approval-threshold (new-threshold uint)`
Updates the approval threshold (contract owner only).
- **Parameters**: `new-threshold` - new threshold (0-10000 scale)
- **Returns**: `(ok true)` on success
- **Errors**: `ERR-NOT-AUTHORIZED`, `ERR-INVALID-PARAMETER`

### Read-Only Functions

#### `get-proposal (proposal-id uint)`
Returns full proposal details including votes, status, and metadata.

#### `get-vote (proposal-id uint) (voter principal)`
Returns vote information for a specific voter on a proposal.

#### `get-proposal-count ()`
Returns the total number of proposals created.

#### `get-voting-power (voter principal)`
Returns the voting power for a specific address.

#### `get-delegate (voter principal)`
Returns the delegate address if delegation is active.

#### `has-met-quorum (proposal-id uint)`
Checks if a proposal has met the quorum requirement.

#### `is-proposal-passed (proposal-id uint)`
Checks if a proposal has passed (met quorum and approval threshold).

#### `get-governance-parameters ()`
Returns current governance configuration including all thresholds and periods.

#### `get-proposal-status (proposal-id uint)`
Returns detailed status information including:
- `is-active` - whether voting is currently open
- `is-concluded` - whether voting has ended
- `is-executed` - whether proposal has been executed
- `is-passed` - whether proposal passed
- `has-quorum` - whether quorum was met
- `blocks-remaining` - blocks until voting ends

## Deployment Guide

### Devnet Deployment

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .GovCore register-voter u1000000)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Update configuration in `settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment Steps

1. Register initial voters with their voting power
2. Configure governance parameters if defaults need adjustment
3. Test proposal creation and voting flow
4. Document contract principal for frontend integration
5. Set up monitoring and analytics

## Security Considerations

### Access Control
- Only token holders can create proposals and vote
- Only the contract owner can modify governance parameters
- Delegation is permissioned by the delegator

### Voting Integrity
- Double voting is prevented through the votes map
- Votes cannot be changed once cast
- Voting power is snapshot at vote time

### Proposal Execution
- Mandatory timelock prevents immediate execution
- Proposals can only be executed if they pass both quorum and approval thresholds
- Executed proposals cannot be re-executed

### Best Practices

1. **Token Integration**: In production, integrate with a proper SPL token contract instead of using `register-voter`
2. **Proposal Actions**: Extend `execute-proposal` to call external contracts based on proposal type
3. **Emergency Procedures**: Consider adding emergency pause functionality
4. **Parameter Changes**: Test governance parameter changes thoroughly before deployment
5. **Delegation Security**: Users should only delegate to trusted addresses
6. **Front-running Protection**: Consider implementing commit-reveal schemes for sensitive proposals
7. **Gas Optimization**: Monitor transaction costs for high-participation proposals

### Known Limitations

- Current implementation uses simple voter registration instead of token contract integration
- Proposal execution is a placeholder and needs implementation for specific actions
- No built-in support for proposal cancellation
- Delegation is simple (no multi-level delegation support)

### Audit Recommendations

Before mainnet deployment, consider:
- Professional smart contract audit
- Formal verification of critical functions
- Economic modeling of governance parameters
- Stress testing with high proposal volume
- Review of timelock and voting period values for your use case

## Architecture

### Data Structures

**Proposals Map**
```clarity
{
  proposer: principal,
  title: (string-ascii 256),
  description: (string-utf8 1024),
  start-block: uint,
  end-block: uint,
  yes-votes: uint,
  no-votes: uint,
  executed: bool,
  concluded: bool,
  execution-block: uint
}
```

**Votes Map**
```clarity
{
  vote: bool,
  power: uint
}
```

### Proposal Lifecycle

1. **Creation**: Token holder creates proposal, voting period begins
2. **Active Voting**: Users cast weighted votes during voting period
3. **Conclusion**: After voting period, proposal is concluded with results
4. **Timelock**: Passed proposals enter mandatory timelock period
5. **Execution**: After timelock, proposal can be executed
6. **Complete**: Proposal marked as executed

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with detailed description

## License

This project is available for use under standard open source licensing terms. Please review the LICENSE file for details.

## Support

For questions, issues, or contributions:
- Open an issue on GitHub
- Review existing documentation
- Check Clarity language documentation at [clarity-lang.org](https://clarity-lang.org/)
- Explore Stacks documentation at [docs.stacks.co](https://docs.stacks.co/)

## Acknowledgments

Built with Clarity for the Stacks blockchain ecosystem. Special thanks to the Stacks community for their continued support and development of decentralized governance tools.
