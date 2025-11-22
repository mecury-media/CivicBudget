# CivicBudget

A participatory democracy smart contract for local spending priorities, enabling community budget voting, project funding allocation, and transparent treasury management on the Stacks blockchain.

## Overview

CivicBudget is a decentralized governance solution that empowers communities to collectively decide how public funds should be allocated. The contract implements a transparent voting mechanism where registered citizens can propose projects, vote on budget allocations, and execute approved funding decisions.

## Features

- **Democratic Proposal System**: Community members can create funding proposals with detailed descriptions and budget requirements
- **Weighted Voting Mechanism**: Configurable voting power system to ensure fair representation
- **Treasury Management**: Transparent tracking of community funds with contribution history
- **Quorum-Based Approval**: Proposals must meet minimum participation thresholds and majority approval
- **Time-Bound Voting**: Configurable voting periods with clear start and end blocks
- **Secure Fund Execution**: Approved proposals automatically transfer funds to designated recipients
- **Contribution Tracking**: Complete transparency of all treasury contributions
- **Governance Controls**: Owner-controlled parameters for voting period and quorum requirements

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3.0
- **Contract Name**: CivicBudget
- **Version**: 1.0.0

### Key Parameters

- **Default Voting Period**: 1008 blocks (~1 week, assuming 10-minute blocks)
- **Default Quorum**: 20% of total voting power
- **Treasury**: Managed in STX tokens

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for development tooling)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CivicBudget
```

2. Navigate to the contract directory:
```bash
cd CivicBudget_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run Clarinet checks:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Contributing to Treasury

Community members can contribute STX to the treasury:

```clarity
(contract-call? .CivicBudget contribute-to-treasury u1000000) ;; Contribute 1 STX
```

### Registering Voters

Contract owner registers eligible voters with voting power:

```clarity
(contract-call? .CivicBudget register-voter 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u100)
```

### Creating a Proposal

Any user can create a budget proposal:

```clarity
(contract-call? .CivicBudget create-proposal
    "Community Park Renovation"
    "Renovate the main park with new playground equipment, benches, and landscaping to improve community recreation spaces."
    u5000000  ;; 5 STX
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Voting on a Proposal

Registered voters can vote on active proposals:

```clarity
;; Vote in favor
(contract-call? .CivicBudget vote u1 true)

;; Vote against
(contract-call? .CivicBudget vote u1 false)
```

### Finalizing a Proposal

After voting period ends, finalize to check if proposal passed:

```clarity
(contract-call? .CivicBudget finalize-proposal u1)
```

### Executing Approved Proposals

Execute approved proposals to transfer funds:

```clarity
(contract-call? .CivicBudget execute-proposal u1)
```

## Contract Functions Documentation

### Public Functions

#### `register-voter`
Registers a voter with specified voting power (owner only).

**Parameters:**
- `voter` (principal): Address of the voter
- `power` (uint): Voting power to assign

**Returns:** `(response bool uint)`

**Errors:**
- `err-owner-only` (u100): Only contract owner can register voters
- `err-invalid-amount` (u108): Power must be greater than 0

---

#### `contribute-to-treasury`
Allows users to contribute STX to the community treasury.

**Parameters:**
- `amount` (uint): Amount of STX to contribute (in microSTX)

**Returns:** `(response bool uint)`

**Errors:**
- `err-invalid-amount` (u108): Amount must be greater than 0

---

#### `create-proposal`
Creates a new budget proposal for community voting.

**Parameters:**
- `title` (string-ascii 100): Proposal title
- `description` (string-ascii 500): Detailed description
- `amount` (uint): Requested funding amount in microSTX
- `recipient` (principal): Address to receive funds if approved

**Returns:** `(response uint uint)` - Returns the proposal ID

**Errors:**
- `err-invalid-amount` (u108): Amount must be greater than 0
- `err-insufficient-funds` (u106): Requested amount exceeds treasury balance

---

#### `vote`
Cast a vote on an active proposal.

**Parameters:**
- `proposal-id` (uint): ID of the proposal to vote on
- `vote-for` (bool): true for approval, false for rejection

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-found` (u101): Proposal does not exist
- `err-unauthorized` (u102): Voter is not registered
- `err-voting-closed` (u104): Voting period has ended or not started
- `err-already-voted` (u107): Voter has already voted on this proposal

---

#### `finalize-proposal`
Finalizes voting and determines if proposal is approved based on quorum and majority.

**Parameters:**
- `proposal-id` (uint): ID of the proposal to finalize

**Returns:** `(response bool uint)` - Returns whether proposal was approved

**Errors:**
- `err-not-found` (u101): Proposal does not exist
- `err-voting-open` (u105): Voting period has not ended
- `err-project-already-funded` (u110): Proposal already executed

---

#### `execute-proposal`
Executes an approved proposal and transfers funds to recipient.

**Parameters:**
- `proposal-id` (uint): ID of the approved proposal

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-found` (u101): Proposal does not exist
- `err-project-not-approved` (u109): Proposal was not approved
- `err-project-already-funded` (u110): Proposal already executed
- `err-voting-open` (u105): Voting period has not ended
- `err-insufficient-funds` (u106): Treasury lacks sufficient funds

---

#### `set-voting-period`
Updates the voting period duration (owner only).

**Parameters:**
- `new-period` (uint): New voting period in blocks

**Returns:** `(response bool uint)`

**Errors:**
- `err-owner-only` (u100): Only contract owner can update
- `err-invalid-amount` (u108): Period must be greater than 0

---

#### `set-quorum-percentage`
Updates the quorum requirement (owner only).

**Parameters:**
- `new-quorum` (uint): New quorum percentage (0-100)

**Returns:** `(response bool uint)`

**Errors:**
- `err-owner-only` (u100): Only contract owner can update
- `err-invalid-amount` (u108): Quorum must be <= 100

---

### Read-Only Functions

#### `get-proposal`
Retrieves full proposal details.

**Parameters:** `proposal-id` (uint)

**Returns:** `(response (optional proposal-data) uint)`

---

#### `get-voting-power`
Gets voting power for a specific address.

**Parameters:** `voter` (principal)

**Returns:** `(response (optional uint) uint)`

---

#### `has-voted`
Checks if an address has voted on a proposal.

**Parameters:**
- `proposal-id` (uint)
- `voter` (principal)

**Returns:** `(response bool uint)`

---

#### `get-vote`
Retrieves vote details for a specific voter and proposal.

**Parameters:**
- `proposal-id` (uint)
- `voter` (principal)

**Returns:** `(response (optional {vote: bool}) uint)`

---

#### `get-treasury-balance`
Returns current treasury balance.

**Returns:** `(response uint uint)`

---

#### `get-total-voting-power`
Returns total registered voting power.

**Returns:** `(response uint uint)`

---

#### `get-proposal-counter`
Returns the total number of proposals created.

**Returns:** `(response uint uint)`

---

#### `get-voting-period`
Returns current voting period setting.

**Returns:** `(response uint uint)`

---

#### `get-quorum-percentage`
Returns current quorum percentage setting.

**Returns:** `(response uint uint)`

---

#### `get-contribution`
Gets total contribution amount for an address.

**Parameters:** `contributor` (principal)

**Returns:** `(response (optional uint) uint)`

---

#### `get-proposal-status`
Returns comprehensive status information for a proposal.

**Parameters:** `proposal-id` (uint)

**Returns:** `(response status-object uint)`

Status object includes:
- `is-active`: Whether voting is currently open
- `is-approved`: Whether proposal passed
- `is-executed`: Whether funds have been transferred
- `votes-for`: Total votes in favor
- `votes-against`: Total votes against

---

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Ensure thorough testing on testnet

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify contract deployment on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment Steps

1. Register initial voters using `register-voter`
2. Configure voting parameters if defaults need adjustment
3. Fund the treasury with initial capital
4. Communicate contract address to community

## Security Notes

### Access Controls

- **Owner Privileges**: The contract owner has exclusive rights to:
  - Register and update voter power
  - Modify voting period duration
  - Adjust quorum percentage requirements

### Important Considerations

- **Voter Registration**: Only the contract owner can register voters. Ensure proper off-chain identity verification before registration.
- **One Vote Per Address**: Each address can only vote once per proposal. Plan voter registration accordingly.
- **Immutable Votes**: Once cast, votes cannot be changed or withdrawn.
- **Treasury Security**: Funds are held by the contract itself using `as-contract`. Only approved proposals can withdraw funds.
- **Voting Period**: Ensure voting periods are long enough for community participation but short enough for timely decisions.
- **Quorum Requirements**: Setting quorum too high may prevent any proposals from passing; too low may not represent the community.

### Best Practices

1. **Test Thoroughly**: Use testnet extensively before mainnet deployment
2. **Start Conservative**: Begin with higher quorum requirements and longer voting periods
3. **Monitor Activity**: Regularly check proposal activity and treasury balance
4. **Document Processes**: Maintain clear off-chain documentation of governance procedures
5. **Emergency Planning**: Have a plan for handling contract upgrades or issues
6. **Transparency**: Publish all proposal outcomes and treasury movements
7. **Community Education**: Ensure voters understand the voting process and implications

### Known Limitations

- No proposal amendment mechanism once created
- No delegation or proxy voting features
- Fixed voting period per proposal (uses global setting at creation time)
- No refund mechanism for rejected proposals
- Owner centralization in voter registration

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Only contract owner can perform this action |
| u101 | `err-not-found` | Proposal or resource not found |
| u102 | `err-unauthorized` | User not registered or authorized |
| u103 | `err-already-exists` | Resource already exists |
| u104 | `err-voting-closed` | Voting period has ended or not started |
| u105 | `err-voting-open` | Voting period still active |
| u106 | `err-insufficient-funds` | Treasury lacks sufficient balance |
| u107 | `err-already-voted` | User has already voted on this proposal |
| u108 | `err-invalid-amount` | Invalid amount or parameter value |
| u109 | `err-project-not-approved` | Proposal was not approved by voters |
| u110 | `err-project-already-funded` | Proposal has already been executed |

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with clear description

## License

This project is provided as-is for educational and community governance purposes. Review and audit the code before using in production environments.

## Support

For questions, issues, or discussions:
- Open an issue in the repository
- Review existing proposals and voting patterns
- Consult Stacks blockchain documentation

## Acknowledgments

Built with Clarity on the Stacks blockchain, enabling Bitcoin-secured smart contracts for participatory democracy and community governance.
