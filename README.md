# ExodusTrade

A decentralized climate migration protocol built on the Stacks blockchain that tracks climate-driven displacement, population flows, and geopolitical shifts through on-chain synthetic derivatives.

## Overview

ExodusTrade enables the creation, trading, and settlement of synthetic derivatives based on climate migration data. The protocol allows users to hedge against or speculate on displacement indices, population flows, and geopolitical risk scores across different regions affected by climate change.

## Features

- **Climate Migration Region Tracking**: Create and monitor regions with real-time displacement indices, population flows, and geopolitical risk scores
- **Synthetic Derivatives**: Trade derivatives based on three core metrics:
  - Displacement Index (0-100 scale)
  - Population Flow (net migration tracking)
  - Geopolitical Risk Score (0-100 scale)
- **Position Management**: Open long or short positions on climate migration derivatives with collateralized exposure
- **Migration Event Reporting**: Authorized oracles can report and verify climate migration events
- **Oracle System**: Decentralized oracle authorization for trusted data updates
- **Automated Settlement**: Derivative settlement mechanism based on actual displacement data at expiration
- **User Balance Management**: Deposit and withdraw funds for derivative trading

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity 3.0
- **Contract Version**: 1.0.0
- **Epoch**: Latest

### Data Structures

#### Regions
- Region ID (uint)
- Name (string-ascii 50)
- Displacement Index (0-100)
- Population Flow (signed integer for net migration)
- Geopolitical Risk (0-100)
- Last Updated (block height)
- Active Status

#### Derivatives
- Derivative ID (uint)
- Region ID
- Derivative Type ("displacement", "flow", "risk")
- Strike Value
- Current Value
- Expiration (block height)
- Collateral Amount
- Creator Address
- Settlement Status

#### Positions
- User Address
- Derivative ID
- Position Type ("long" or "short")
- Amount
- Entry Price
- Collateral

#### Migration Events
- Event ID
- Region ID
- Event Type ("displacement", "climate-event", "conflict")
- Severity (0-100)
- Affected Population
- Timestamp
- Reporter Address
- Verification Status

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js 14+ (for testing)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ExodusTrade
```

2. Navigate to the contract directory:
```bash
cd ExodusTrade_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check the contract:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Creating a Climate Migration Region

Only the contract owner can create new regions:

```clarity
(contract-call? .ExodusTrade create-region
    "Sub-Saharan Africa"
    u45  ;; Initial displacement index
    u60  ;; Initial geopolitical risk
)
```

### Creating a Derivative

Users can create derivatives based on regional climate migration metrics:

```clarity
(contract-call? .ExodusTrade create-derivative
    u1                    ;; region-id
    "displacement"        ;; derivative type
    u50                   ;; strike value
    u10000                ;; expiration block height
    u1000                 ;; collateral amount
)
```

### Opening a Position

Take a long or short position on a derivative:

```clarity
(contract-call? .ExodusTrade open-position
    u1          ;; derivative-id
    "long"      ;; position type
    u100        ;; amount
    u500        ;; collateral
)
```

### Reporting a Migration Event

Authorized oracles can report climate migration events:

```clarity
(contract-call? .ExodusTrade report-migration-event
    u1                      ;; region-id
    "climate-event"         ;; event type
    u75                     ;; severity
    u50000                  ;; affected population
)
```

### Updating Region Data

Oracles update regional metrics with verified data:

```clarity
(contract-call? .ExodusTrade update-region-data
    u1          ;; region-id
    u52         ;; displacement index
    15000       ;; population flow (positive = outflow)
    u65         ;; geopolitical risk
)
```

### Settling a Derivative

After expiration, users can settle their positions:

```clarity
(contract-call? .ExodusTrade settle-derivative u1)
```

### Managing Funds

Deposit funds for trading:
```clarity
(contract-call? .ExodusTrade deposit u10000)
```

Withdraw available funds:
```clarity
(contract-call? .ExodusTrade withdraw u5000)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

**create-region**
- **Access**: Contract owner only
- **Parameters**: name, initial-displacement, initial-risk
- **Returns**: New region ID
- **Description**: Creates a new climate migration region for tracking

**authorize-oracle**
- **Access**: Contract owner only
- **Parameters**: oracle (principal)
- **Description**: Authorizes an oracle to update region data and report events

**revoke-oracle**
- **Access**: Contract owner only
- **Parameters**: oracle (principal)
- **Description**: Revokes oracle authorization

**verify-migration-event**
- **Access**: Contract owner only
- **Parameters**: event-id
- **Description**: Verifies a reported migration event

#### Trading Functions

**create-derivative**
- **Access**: Public
- **Parameters**: region-id, derivative-type, strike-value, expiration, collateral-amount
- **Returns**: New derivative ID
- **Description**: Creates a synthetic derivative for climate migration exposure

**open-position**
- **Access**: Public
- **Parameters**: derivative-id, position-type, amount, collateral-amount
- **Description**: Opens a long or short position on a derivative

**settle-derivative**
- **Access**: Public
- **Parameters**: derivative-id
- **Description**: Settles an expired derivative and distributes payouts

**deposit**
- **Access**: Public
- **Parameters**: amount
- **Description**: Deposits funds into user balance for trading

**withdraw**
- **Access**: Public
- **Parameters**: amount
- **Description**: Withdraws available funds from user balance

#### Oracle Functions

**report-migration-event**
- **Access**: Owner or authorized oracles
- **Parameters**: region-id, event-type, severity, affected-population
- **Returns**: New event ID
- **Description**: Reports a climate migration event

**update-region-data**
- **Access**: Owner or authorized oracles
- **Parameters**: region-id, displacement-index, population-flow, geopolitical-risk
- **Description**: Updates regional climate migration metrics

### Read-Only Functions

**get-region**
- **Parameters**: region-id
- **Returns**: Region data or none
- **Description**: Retrieves information about a specific region

**get-derivative**
- **Parameters**: derivative-id
- **Returns**: Derivative data or none
- **Description**: Retrieves information about a specific derivative

**get-position**
- **Parameters**: user, derivative-id
- **Returns**: Position data or none
- **Description**: Retrieves a user's position in a derivative

**get-migration-event**
- **Parameters**: event-id
- **Returns**: Event data or none
- **Description**: Retrieves information about a migration event

**get-user-balance**
- **Parameters**: user
- **Returns**: User balance object
- **Description**: Retrieves a user's trading balance

**is-oracle-authorized**
- **Parameters**: oracle
- **Returns**: Authorization status
- **Description**: Checks if an address is an authorized oracle

**get-contract-stats**
- **Returns**: Contract statistics
- **Description**: Returns total regions, derivatives, events, and pause status

### Private Functions

**calculate-payout**
- **Description**: Calculates settlement payout based on position type and market movement

**get-settlement-value**
- **Description**: Determines settlement value based on derivative type and current regional data

## Error Codes

- `u100`: Owner-only operation
- `u101`: Resource not found
- `u102`: Resource already exists
- `u103`: Invalid amount
- `u104`: Unauthorized access
- `u105`: Invalid price
- `u106`: Insufficient balance
- `u107`: Derivative expired
- `u108`: Invalid parameters

## Deployment Guide

### Local Deployment (Devnet)

1. Start the local development environment:
```bash
clarinet integrate
```

2. Deploy the contract in the Clarinet console:
```clarity
::deploy_contract ExodusTrade
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify the deployment:
```bash
clarinet console --testnet
```

### Mainnet Deployment

1. Review and configure `settings/Mainnet.toml`

2. Ensure thorough testing and auditing has been completed

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify the contract on the Stacks Explorer

## Security Notes

### Access Control

- **Contract Owner**: Has exclusive rights to create regions, authorize oracles, and verify events
- **Authorized Oracles**: Can update region data and report migration events
- **Public Users**: Can create derivatives, open positions, and settle contracts

### Collateral Management

- All positions require collateral to be locked in the contract
- Collateral is automatically managed during position opening and settlement
- Users can only withdraw available (unlocked) balances

### Settlement Mechanism

- Derivatives can only be settled after expiration block height
- Settlement values are calculated based on current region data at expiration
- Payouts are determined by position type (long/short) and price movement
- Each derivative can only be settled once

### Oracle Trust Model

- Oracle authorization is controlled by the contract owner
- Multiple oracles can be authorized for decentralization
- Migration events require verification from the contract owner before being considered final
- Region data updates are immediately effective but should be monitored for accuracy

### Parameter Validation

- Displacement indices and risk scores are capped at 100
- All collateral amounts must be greater than zero
- Expiration blocks must be in the future when creating derivatives
- Sufficient balance checks prevent overdrafts

### Recommended Security Practices

1. **Oracle Selection**: Only authorize trusted data providers with verified track records
2. **Gradual Rollout**: Start with small collateral limits during initial deployment
3. **Monitoring**: Implement off-chain monitoring for unusual activity patterns
4. **Data Verification**: Cross-reference oracle data with multiple sources
5. **Emergency Procedures**: Establish clear protocols for handling oracle failures or data disputes
6. **Regular Audits**: Conduct periodic security audits of the contract and oracle infrastructure
7. **User Education**: Ensure users understand the risks of derivative trading and climate data volatility

### Known Limitations

- The contract does not implement STX transfers; balance management is internal
- No automatic oracle data validation mechanism
- Settlement calculations use simplified linear payout models
- Population flow values are converted to absolute values for "flow" type derivatives

## License

This project is provided as-is for educational and research purposes. Review all code thoroughly before deployment.

## Contributing

Contributions are welcome. Please ensure all changes include appropriate tests and documentation.

## Support

For issues, questions, or contributions, please open an issue in the project repository.
