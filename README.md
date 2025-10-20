# Swink - Gaming Guild Management Protocol

Swink is a comprehensive smart contract protocol built on the Stacks blockchain that revolutionizes gaming guild management, scholar programs, and earnings distribution for Web3 gaming ecosystems.

## Overview

Swink provides guilds with the infrastructure to onboard scholars (players without initial capital), manage gaming assets, track performance metrics, and automate transparent earnings distribution. The protocol enforces trustless revenue sharing between scholars, guild owners, and managers while maintaining complete on-chain transparency.

## Key Features

### Guild Management
- **Multi-Guild Support**: Create and manage multiple gaming guilds with unique configurations
- **Flexible Revenue Splits**: Configure custom earnings distribution between scholars, guilds, and managers using basis points (10000 = 100%)
- **Guild Treasury**: Automated treasury management with secure withdrawal mechanisms
- **Status Management**: Control guild states (Active, Inactive, Suspended)
- **Manager Authorization**: Delegate operational responsibilities to trusted managers

### Scholar Programs
- **Scholarship Lifecycle**: Complete workflow from onboarding to completion
- **Duration-Based Programs**: Set scholarship periods with start and end blocks
- **Performance Tracking**: Record and monitor scholar performance metrics on-chain
- **Automated Earnings**: Transparent earnings accumulation with claim cooldown protection
- **Scale**: Support up to 100 scholars per guild

### Earnings Distribution
- **Multi-Tier Splits**: Configurable distribution across scholars, guilds, and managers
- **Platform Fees**: Built-in fee mechanism (default 2.5%, max 10%)
- **Claim Mechanism**: Scholars and managers can claim accumulated earnings with cooldown protection
- **Treasury Management**: Separate balance tracking for each guild
- **Transparent Accounting**: All earnings and distributions recorded on-chain

### Performance & Reputation
- **Performance Metrics**: Track games played, earnings generated, and performance scores
- **Period-Based Recording**: Historical performance data by time period
- **Reputation System**: Build on-chain reputation through consistent performance
- **Performance Scores**: Normalized scoring system (0-100 scale)

## Architecture

### Core Components

**Guild Registry**: Central registry maintaining guild metadata, ownership, and statistics

**Scholar Management**: Handles scholar onboarding, status tracking, and lifecycle management

**Earnings Engine**: Calculates and distributes earnings according to configured splits

**Performance Tracker**: Records and stores performance metrics for reputation building

**Treasury System**: Manages separate treasuries for guilds and platform fees

### Data Structures

The contract uses optimized Clarity maps for efficient data storage:
- `guilds`: Guild metadata and statistics
- `guild-revenue-splits`: Revenue distribution configurations
- `scholars`: Scholar program details and earnings
- `guild-scholars`: Guild-to-scholar relationship mapping
- `guild-managers`: Manager authorizations and earnings
- `performance-records`: Historical performance data
- `guild-treasuries`: Guild balance tracking

### Security Features

- **Role-Based Access Control**: Separate permissions for owners, managers, and scholars
- **Input Validation**: Comprehensive parameter validation on all functions
- **Reentrancy Protection**: Proper state updates before external calls
- **Emergency Pause**: Contract-wide pause mechanism for emergency situations
- **Claim Cooldown**: Protection against rapid claim exploits (~1 day cooldown)
- **Balance Checks**: Ensures sufficient funds before transfers

## Usage Guide

### For Guild Owners

**Create a Guild**
```clarity
(contract-call? .swink create-guild 
    "My Gaming Guild"           ;; Guild name
    "https://guild.com/meta"    ;; Metadata URL
    u6000                       ;; Scholar split (60%)
    u3000                       ;; Guild split (30%)
    u1000)                      ;; Manager split (10%)
```

**Update Revenue Split**
```clarity
(contract-call? .swink update-revenue-split 
    u1                          ;; Guild ID
    u7000                       ;; New scholar split (70%)
    u2000                       ;; New guild split (20%)
    u1000)                      ;; New manager split (10%)
```

**Add a Manager**
```clarity
(contract-call? .swink add-guild-manager 
    u1                          ;; Guild ID
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)  ;; Manager address
```

**Withdraw from Treasury**
```clarity
(contract-call? .swink withdraw-guild-treasury 
    u1                          ;; Guild ID
    u1000000)                   ;; Amount in microSTX
```

**Update Guild Status**
```clarity
(contract-call? .swink update-guild-status 
    u1                          ;; Guild ID
    u2)                         ;; Status (1=Active, 2=Inactive, 3=Suspended)
```

### For Guild Managers

**Create Scholarship**
```clarity
(contract-call? .swink create-scholarship 
    u1                          ;; Guild ID
    'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC  ;; Scholar address
    u4320)                      ;; Duration (~30 days)
```

**Record Scholar Earnings**
```clarity
(contract-call? .swink record-scholar-earnings 
    u1                          ;; Scholar ID
    u5000000)                   ;; Earnings amount in microSTX
```

**Record Performance**
```clarity
(contract-call? .swink record-performance 
    u1                          ;; Scholar ID
    u202501                     ;; Period (e.g., January 2025)
    u150                        ;; Games played
    u10000000                   ;; Earnings generated
    u8500)                      ;; Performance score (85.00%)
```

**Terminate Scholarship**
```clarity
(contract-call? .swink terminate-scholarship 
    u1)                         ;; Scholar ID
```

**Claim Manager Earnings**
```clarity
(contract-call? .swink claim-manager-earnings 
    u1)                         ;; Guild ID
```

### For Scholars

**Claim Earnings**
```clarity
(contract-call? .swink claim-scholar-earnings 
    u1)                         ;; Scholar ID
```

### Query Functions

**Get Guild Information**
```clarity
(contract-call? .swink get-guild u1)
(contract-call? .swink get-guild-revenue-split u1)
(contract-call? .swink get-guild-treasury u1)
```

**Get Scholar Information**
```clarity
(contract-call? .swink get-scholar u1)
(contract-call? .swink get-guild-scholar u1 'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC)
```

**Get Performance Data**
```clarity
(contract-call? .swink get-performance-record u1 u202501)
```

**Check Manager Status**
```clarity
(contract-call? .swink is-guild-manager u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

**Calculate Earnings Distribution**
```clarity
(contract-call? .swink calculate-earnings-distribution u5000000 u1)
```

## Integration Guide

### Game Integration

Games can integrate with Swink to automatically record scholar earnings:

1. **Authenticate**: Verify the player is an active scholar
2. **Track Earnings**: Monitor in-game earnings or rewards
3. **Record On-Chain**: Call `record-scholar-earnings` to update the contract
4. **Distribute**: Earnings are automatically split according to guild configuration

### Guild Dashboard Integration

Build management interfaces using read-only functions:

```clarity
;; Get all guild data
(get-guild guild-id)
(get-guild-revenue-split guild-id)
(get-guild-treasury guild-id)

;; Monitor scholar performance
(get-scholar scholar-id)
(get-performance-record scholar-id period)

;; Check claimable earnings
(get-manager-earnings guild-id manager-address)
```

### Analytics & Reporting

The contract provides comprehensive data for analytics:
- Total earnings per guild
- Scholar performance metrics
- Distribution history
- Treasury balances
- Platform fee collection

## Economic Model

### Revenue Distribution Flow

1. **Earnings Generated**: Scholar earns rewards in a supported game
2. **Platform Fee**: Deducted first (default 2.5%)
3. **Revenue Split**: Remaining amount split according to guild configuration
   - Scholar receives their percentage
   - Guild treasury receives its percentage
   - Manager receives their percentage
4. **Accumulation**: All parties accumulate earnings on-chain
5. **Claims**: Each party can claim when ready (respecting cooldowns)

### Example Distribution

If a scholar generates 1000 STX with default settings (60/30/10 split):
- Platform fee: 25 STX (2.5%)
- Distributable: 975 STX
- Scholar: 585 STX (60%)
- Guild: 292.5 STX (30%)
- Manager: 97.5 STX (10%)

## Contract Constants

| Constant | Value | Description |
|----------|-------|-------------|
| MAX_SCHOLARS_PER_GUILD | 100 | Maximum scholars per guild |
| MAX_REVENUE_SPLIT | 10000 | 100% in basis points |
| MIN_SCHOLARSHIP_DURATION | 144 | ~1 day minimum duration |
| CLAIM_COOLDOWN | 144 | ~1 day between claims |
| PERFORMANCE_DECIMALS | 100 | Performance score precision |

## Status Codes

### Guild Status
- `1`: Active - Fully operational
- `2`: Inactive - Temporarily disabled
- `3`: Suspended - Administrative hold

### Scholar Status
- `1`: Pending - Awaiting activation
- `2`: Active - Currently earning
- `3`: Completed - Successfully finished
- `4`: Terminated - Ended early

## Use Cases

### Play-to-Earn Guilds
Enable players without capital to participate in blockchain games by providing them with NFT assets and taking a percentage of their earnings.

### Esports Organizations
Manage professional gaming teams with transparent salary distributions and performance tracking.

### Game Testing Programs
Reward beta testers and QA contributors with automated earnings distribution based on participation.

### Community DAOs
Decentralized gaming communities can use Swink to manage shared assets and distribute rewards fairly.

### Scholarship Programs
Educational gaming initiatives can track student performance and distribute stipends automatically.

## Advanced Features

### Multi-Manager Support
Guilds can authorize multiple managers for operational scaling. Each manager:
- Can create and manage scholarships
- Records earnings for scholars
- Accumulates their own earnings percentage
- Claims independently

### Performance-Based Incentives
The on-chain performance tracking enables:
- Reputation building for scholars
- Performance-based scholarship renewals
- Bonus distribution mechanisms
- Leaderboards and competitions

### Treasury Management
Guild treasuries provide:
- Reserve funds for guild operations
- Buffer for reward payments
- Investment capital for guild growth
- Emergency funds

### Extensibility
The contract is designed for future enhancements:
- NFT asset tracking and lending
- Governance integration for DAO management
- Cross-chain bridge compatibility
- Additional game integrations

## Best Practices

### For Guild Owners
1. Set reasonable revenue splits that incentivize scholars while sustaining guild operations
2. Regularly review scholar performance and adjust programs accordingly
3. Maintain adequate treasury reserves for operational expenses
4. Use multiple managers to distribute operational workload
5. Update metadata URLs to reflect current guild information

### For Managers
1. Record earnings promptly after game sessions
2. Document performance metrics consistently
3. Communicate clearly with scholars about expectations
4. Review scholarship durations and renew high performers
5. Claim earnings regularly to maintain cash flow

### For Scholars
1. Understand your revenue split before accepting a scholarship
2. Track your performance metrics to build reputation
3. Claim earnings after cooldown periods
4. Communicate with managers about game participation
5. Honor scholarship terms and duration commitments

## Security Considerations

The contract implements multiple security layers:

**Access Control**: All sensitive functions verify caller permissions before execution

**Input Validation**: Revenue splits must total 100%, durations meet minimums, amounts are positive

**State Protection**: Contract pause mechanism allows emergency intervention

**Cooldown Mechanisms**: Prevents rapid claim exploitation and gaming the system

**Balance Verification**: All transfers check sufficient balance before execution

**Separation of Concerns**: Treasury, earnings, and fee tracking are isolated

## Testing Strategy

Comprehensive testing should cover:

**Unit Tests**: Individual function behavior and edge cases

**Integration Tests**: Multi-function workflows and state transitions

**Access Control Tests**: Verify permission checks work correctly

**Economic Tests**: Validate earnings calculations and distributions

**Edge Cases**: Boundary values, maximum scholars, split calculations

**Security Tests**: Attempt unauthorized access and exploit prevention

## Deployment Checklist

Before deploying to mainnet:

1. Audit revenue split calculations for precision
2. Test claim cooldown mechanisms
3. Verify platform fee calculations
4. Test emergency pause functionality
5. Validate all access control checks
6. Review treasury management functions
7. Test with maximum scholar loads
8. Verify all status transitions
9. Test edge cases for earnings distribution
10. Security audit by qualified auditors

## Governance & Upgrades

While the current contract is immutable once deployed, future versions can:
- Implement upgrade mechanisms through proxy patterns
- Add governance voting for parameter changes
- Introduce community proposals for feature additions
- Enable cross-contract interactions for ecosystem growth
