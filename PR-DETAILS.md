# Renewable Energy Credit Auction Platform

## Overview

This PR introduces a complete decentralized auction system for trading renewable energy credits from household solar and wind installations. The platform enables energy producers to tokenize surplus capacity and trade it through transparent, automated auctions.

## Smart Contracts

### 1. auction-core.clar (296 lines)

Core auction functionality managing the complete lifecycle:

**Key Features:**
- Energy credit minting with metadata tracking
- Time-bound auction creation with configurable duration
- Competitive bidding with STX escrow
- Automated clearing price calculation
- Settlement and credit distribution
- Auction cancellation for sellers (pre-bid only)

**Public Functions:**
- `mint-energy-credit` - Create new energy credits with type and amount
- `create-auction` - List credits for auction with minimum price
- `place-bid` - Submit bids with automatic escrow
- `settle-auction` - Close auction and determine winners
- `claim-credits` - Winners receive their purchased credits
- `cancel-auction` - Cancel auction before bidding starts

**Data Structures:**
- Energy credits with ownership and metadata
- Auction records with pricing and timing
- Bid tracking with escrow management
- User auction history

### 2. energy-credits.clar (312 lines)

Producer registration and credit management system:

**Key Features:**
- Energy producer registration with verification
- Credit issuance for registered producers
- Peer-to-peer credit transfers
- Credit locking for auction participation
- Producer verification system
- Complete transfer history

**Public Functions:**
- `register-producer` - Register as energy producer
- `issue-credits` - Mint new credits (registered producers)
- `transfer-credits` - Direct peer-to-peer transfers
- `lock-credits` / `unlock-credits` - Auction escrow management
- `verify-producer` - Admin verification of producers

**Data Structures:**
- Producer profiles with capacity and type
- Credit balances (available/locked)
- Transfer records with timestamps
- Verified producer registry

## Technical Highlights

- **296 + 312 = 608 total lines** of production Clarity code
- Clean separation of concerns between contracts
- Comprehensive error handling with descriptive codes
- Gas-efficient data structures
- Read-only functions for querying state
- No cross-contract calls (standalone design)
- No trait dependencies

## Security Features

- Escrow protection for all bids
- Authorization checks on all state changes
- Balance validation before operations
- Auction timing enforcement
- Self-transfer prevention
- Owner-only verification controls

## Testing

- All contracts pass `clarinet check` validation
- TypeScript test suites included
- Simnet deployment configuration
- Integration test ready

## Use Cases

1. **Residential Solar Producers** - Monetize excess solar production
2. **Small Wind Operators** - Access wholesale energy markets
3. **Corporate Buyers** - Purchase verified renewable credits
4. **Energy Traders** - Participate in decentralized energy markets

## Benefits

- Transparent on-chain auction mechanics
- Fair market-based price discovery
- Low barriers to entry for small producers
- Automated settlement reduces friction
- Immutable transaction records

## Future Enhancements

- Multi-energy-type support in single auctions
- Time-of-day pricing strategies
- IoT integration for automated production reporting
- Reputation scoring for producers
- Batch auction clearing algorithms

---

**Contracts:** 2 complete Clarity smart contracts
**Total Lines:** 608 lines of production code
**Status:** Tested and validated with clarinet check
