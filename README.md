# MergeChain

A decentralized merger and acquisition (M&A) approval protocol built on Stacks blockchain that enables transparent corporate restructuring through supermajority voting and escrow-locked execution.

## Overview

MergeChain is a smart contract system designed to facilitate corporate merger and acquisition proposals with configurable supermajority voting thresholds, escrow-locked funds, and time-based execution. The protocol ensures transparent governance for corporate restructuring decisions by requiring shareholder approval through weighted voting.

## Features

- **Supermajority Voting**: Configurable approval thresholds with minimum 67% requirement
- **Escrow-Locked Execution**: Automatic fund locking and release based on proposal outcomes
- **Weighted Voting**: Shareholder voting power proportional to share ownership
- **Time-Bound Proposals**: Flexible voting periods between 1-30 days
- **Transparent Governance**: On-chain tracking of all votes and proposal states
- **Shareholder Management**: Registry system for managing voting participants
- **Automatic Settlement**: Smart execution of approved proposals and refunds for rejected ones
- **Emergency Controls**: Owner-managed emergency withdrawal for stuck funds

## Technical Specifications

**Blockchain**: Stacks
**Language**: Clarity
**Version**: 1.0.0
**Clarity Version**: 3

### Key Parameters

- **Minimum Supermajority Threshold**: 67% (6700 basis points out of 10000)
- **Maximum Voting Period**: 4320 blocks (approximately 30 days)
- **Minimum Voting Period**: 144 blocks (approximately 1 day)
- **Default Total Shares**: 10,000
- **Governance Fee**: 100 microSTX

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller not authorized for this action |
| u101 | ERR-PROPOSAL-NOT-FOUND | Proposal ID does not exist |
| u102 | ERR-PROPOSAL-EXPIRED | Proposal voting period has ended |
| u103 | ERR-PROPOSAL-ALREADY-EXECUTED | Proposal has already been executed |
| u104 | ERR-PROPOSAL-NOT-APPROVED | Proposal did not meet approval threshold |
| u105 | ERR-ALREADY-VOTED | Shareholder has already voted on this proposal |
| u106 | ERR-NOT-SHAREHOLDER | Caller is not a registered shareholder |
| u107 | ERR-INSUFFICIENT-VOTES | Not enough votes to execute |
| u108 | ERR-VOTING-CLOSED | Voting period is closed |
| u109 | ERR-INVALID-THRESHOLD | Invalid threshold configuration |
| u110 | ERR-ESCROW-FAILED | Escrow operation failed |
| u111 | ERR-INVALID-AMOUNT | Invalid amount specified |
| u112 | ERR-PROPOSAL-STILL-ACTIVE | Proposal is still in voting period |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment and interaction

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd MergeChain
```

2. Install dependencies:
```bash
npm install
```

3. Test the contract:
```bash
clarinet test
```

4. Start local development environment:
```bash
clarinet console
```

## Usage Examples

### 1. Add Shareholders (Contract Owner Only)

```clarity
;; Add a shareholder with 1000 voting shares
(contract-call? .MergeChain add-shareholder 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1000)
```

### 2. Create M&A Proposal

```clarity
;; Create a proposal for acquiring "Target Corp"
;; Parameters: target-company, deal-value, description, escrow-amount, approval-threshold, voting-period
(contract-call? .MergeChain create-proposal
    "Target Corp"
    u50000000000  ;; 50,000 STX deal value
    u"Proposal to acquire Target Corp to expand market presence in the fintech sector"
    u5000000      ;; 5 STX escrow
    u7500         ;; 75% approval threshold
    u1440         ;; 10 day voting period (1440 blocks)
)
```

### 3. Vote on Proposal

```clarity
;; Vote in favor of proposal ID 0
(contract-call? .MergeChain vote u0 true)

;; Vote against proposal ID 0
(contract-call? .MergeChain vote u0 false)
```

### 4. Execute Approved Proposal

```clarity
;; Execute proposal ID 0 after voting period ends (if approved)
(contract-call? .MergeChain execute-proposal u0)
```

### 5. Reject Failed Proposal

```clarity
;; Reject proposal ID 0 after voting period ends (if not approved)
(contract-call? .MergeChain reject-proposal u0)
```

### 6. Query Proposal Status

```clarity
;; Get proposal details
(contract-call? .MergeChain get-proposal u0)

;; Get detailed proposal status including approval state
(contract-call? .MergeChain get-proposal-status u0)

;; Check escrow status
(contract-call? .MergeChain get-escrow u0)
```

### 7. Query Shareholder Information

```clarity
;; Get shareholder details
(contract-call? .MergeChain get-shareholder 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Calculate voting power
(contract-call? .MergeChain calculate-voting-power 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get total shares
(contract-call? .MergeChain get-total-shares)
```

### 8. Update Shareholder Status

```clarity
;; Deactivate a shareholder (owner only)
(contract-call? .MergeChain update-shareholder-status 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM false)
```

## Contract Functions Documentation

### Public Functions

#### add-shareholder
```clarity
(add-shareholder (shareholder principal) (shares uint))
```
Adds a new shareholder to the registry with specified voting shares. Only callable by contract owner.

**Parameters:**
- `shareholder`: Principal address of the shareholder
- `shares`: Number of voting shares to allocate

**Returns:** `(ok bool)`

---

#### update-shareholder-status
```clarity
(update-shareholder-status (shareholder principal) (is-active bool))
```
Updates the active status of an existing shareholder. Only callable by contract owner.

**Parameters:**
- `shareholder`: Principal address of the shareholder
- `is-active`: Boolean flag for active status

**Returns:** `(ok bool)`

---

#### create-proposal
```clarity
(create-proposal
    (target-company (string-ascii 256))
    (deal-value uint)
    (description (string-utf8 1024))
    (escrow-amount uint)
    (approval-threshold uint)
    (voting-period uint)
)
```
Creates a new M&A proposal with escrow lock. Only active shareholders can create proposals.

**Parameters:**
- `target-company`: Name of the target company (max 256 characters)
- `deal-value`: Total value of the deal in microSTX
- `description`: Detailed proposal description (max 1024 characters)
- `escrow-amount`: Amount of STX to lock in escrow
- `approval-threshold`: Required approval percentage in basis points (6700-10000)
- `voting-period`: Duration of voting in blocks (144-4320)

**Returns:** `(ok uint)` - Proposal ID

**Requirements:**
- Caller must be an active shareholder
- Approval threshold >= 67% (6700 basis points)
- Voting period between 1-30 days (144-4320 blocks)
- Deal value and escrow amount > 0
- Sufficient STX balance for escrow

---

#### vote
```clarity
(vote (proposal-id uint) (vote-for bool))
```
Casts a weighted vote on an active proposal. Each shareholder can vote once per proposal.

**Parameters:**
- `proposal-id`: ID of the proposal to vote on
- `vote-for`: true for yes, false for no

**Returns:** `(ok bool)`

**Requirements:**
- Caller must be an active shareholder
- Proposal must be in voting period
- Shareholder has not already voted
- Proposal not yet executed

---

#### execute-proposal
```clarity
(execute-proposal (proposal-id uint))
```
Executes an approved proposal after voting period ends, releasing escrowed funds to proposer.

**Parameters:**
- `proposal-id`: ID of the proposal to execute

**Returns:** `(ok bool)`

**Requirements:**
- Voting period must have ended
- Proposal must be approved (met threshold)
- Proposal not already executed
- Escrow not already released

---

#### reject-proposal
```clarity
(reject-proposal (proposal-id uint))
```
Rejects a failed proposal after voting period ends, refunding escrowed funds to proposer.

**Parameters:**
- `proposal-id`: ID of the proposal to reject

**Returns:** `(ok bool)`

**Requirements:**
- Voting period must have ended
- Proposal must not be approved
- Proposal not already executed
- Escrow not already released

---

#### emergency-withdraw
```clarity
(emergency-withdraw (proposal-id uint))
```
Emergency function for contract owner to withdraw stuck funds from executed proposals.

**Parameters:**
- `proposal-id`: ID of the proposal

**Returns:** `(ok bool)`

**Requirements:**
- Caller must be contract owner
- Proposal must be executed

---

### Read-Only Functions

#### get-proposal
```clarity
(get-proposal (proposal-id uint))
```
Returns complete proposal data including votes, timing, and execution status.

**Returns:** `(ok (optional proposal-data))`

---

#### get-shareholder
```clarity
(get-shareholder (address principal))
```
Returns shareholder information including shares and active status.

**Returns:** `(ok (optional shareholder-data))`

---

#### get-vote
```clarity
(get-vote (proposal-id uint) (voter principal))
```
Returns voting record for a specific shareholder on a specific proposal.

**Returns:** `(ok (optional vote-data))`

---

#### get-escrow
```clarity
(get-escrow (proposal-id uint))
```
Returns escrow information for a proposal.

**Returns:** `(ok (optional escrow-data))`

---

#### get-total-shares
```clarity
(get-total-shares)
```
Returns the total number of voting shares in the system.

**Returns:** `(ok uint)`

---

#### get-proposal-status
```clarity
(get-proposal-status (proposal-id uint))
```
Returns comprehensive status information including active state, approval state, and vote tallies.

**Returns:** `(ok status-object)`

---

#### calculate-voting-power
```clarity
(calculate-voting-power (shareholder principal))
```
Calculates and returns the current voting power of a shareholder.

**Returns:** `(ok uint)`

---

## Deployment Guide

### Local Deployment (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contract
```

3. Initialize shareholders:
```clarity
(contract-call? .MergeChain add-shareholder 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u3000)
(contract-call? .MergeChain add-shareholder 'ST1SJ3DTE5DN7X54YDH5D64R3BCB6A2AG2ZQ8YPD5 u2000)
```

### Testnet Deployment

1. Configure your Stacks wallet for testnet
2. Update deployment configuration in `Clarinet.toml`
3. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Audit the contract thoroughly
2. Configure mainnet deployment:
```bash
clarinet deployments generate --mainnet
```
3. Review and deploy:
```bash
clarinet deployments apply --mainnet
```

## Security Notes

### Best Practices

1. **Shareholder Management**
   - Only contract owner can add or modify shareholders
   - Verify shareholder addresses before adding
   - Regularly audit active shareholder list

2. **Proposal Creation**
   - Ensure adequate escrow amounts to discourage spam proposals
   - Set realistic voting periods (consider quorum requirements)
   - Use appropriate approval thresholds (minimum 67%)

3. **Voting**
   - One vote per shareholder per proposal (enforced)
   - Votes are weighted by share ownership
   - Votes cannot be changed once cast

4. **Execution**
   - Proposals can only be executed after voting period ends
   - Automatic approval check based on threshold
   - Escrow automatically released to proposer on approval

5. **Emergency Controls**
   - Emergency withdrawal only for executed proposals
   - Only contract owner can trigger emergency withdrawal
   - Use only for recovering stuck funds

### Security Considerations

- **Front-running**: Votes are public on-chain; consider timing strategies
- **Sybil Resistance**: Share-weighted voting provides natural Sybil resistance
- **Escrow Safety**: Funds are locked in contract until proposal resolution
- **Time Manipulation**: Uses block height for timing (not block time)
- **Double Voting**: Prevented by vote tracking in proposals map
- **Reentrancy**: Protected by Clarity's design (no external calls during execution)

### Audit Recommendations

Before mainnet deployment:
- Conduct thorough security audit
- Test all edge cases in proposal lifecycle
- Verify escrow lock/release mechanisms
- Test emergency withdrawal scenarios
- Validate voting power calculations
- Review shareholder management controls

## Architecture

### Data Structures

**Shareholders Map**
```clarity
{
    shares: uint,
    is-active: bool
}
```

**Proposals Map**
```clarity
{
    proposer: principal,
    target-company: (string-ascii 256),
    deal-value: uint,
    description: (string-utf8 1024),
    escrow-amount: uint,
    approval-threshold: uint,
    votes-for: uint,
    votes-against: uint,
    start-block: uint,
    end-block: uint,
    executed: bool,
    approved: bool,
    escrow-locked: bool
}
```

**Votes Map**
```clarity
{
    vote-for: bool,
    vote-weight: uint,
    block-height: uint
}
```

**Escrow Map**
```clarity
{
    amount: uint,
    released: bool
}
```

### Workflow

1. **Initialization**: Contract owner adds shareholders with voting shares
2. **Proposal Creation**: Active shareholder creates proposal with escrow lock
3. **Voting Period**: Shareholders cast weighted votes during voting window
4. **Vote Tallying**: Contract tracks votes-for and votes-against
5. **Execution**: After voting period, proposal is executed or rejected based on approval threshold
6. **Settlement**: Escrow released to proposer (if approved) or refunded (if rejected)

## Testing

Run the test suite:
```bash
clarinet test
```

Run specific test file:
```bash
clarinet test tests/MergeChain_test.ts
```

Check contract syntax:
```bash
clarinet check
```

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## License

This project is provided as-is for educational and development purposes.

## Support

For issues, questions, or contributions, please open an issue in the repository.

## Disclaimer

This smart contract is provided for educational purposes. Conduct thorough security audits and testing before deploying to mainnet with real funds. The authors assume no liability for losses incurred through use of this contract.
