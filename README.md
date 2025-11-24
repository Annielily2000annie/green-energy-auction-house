# Green Energy Auction House

A decentralized auction platform built on Stacks blockchain for trading renewable energy credits from household solar and wind installations.

## Overview

The Green Energy Auction House enables households with surplus renewable energy capacity to tokenize and auction their excess production as tradable credits. This creates a transparent marketplace where buyers can bid on renewable energy credits with automated price discovery and settlement.

## Core Features

### Energy Credit Tokenization
- Households mint energy credits representing their surplus solar/wind production
- Each credit represents a standardized unit of renewable energy (kWh)
- Credits are tracked on-chain with full transparency

### Decentralized Auction System
- Sellers create time-bound auctions for their energy credits
- Multiple buyers can place competitive bids
- Automated clearing price calculation based on bid volume
- Fair price discovery through market mechanisms

### Automated Settlement
- Periodic settlement windows for batch processing
- Automatic winner determination and credit transfers
- Secure escrow of STX payments during bidding
- Instant settlement when auctions close

## Smart Contracts

### auction-core.clar
The main contract managing the entire auction lifecycle:
- Credit minting and tracking
- Auction creation and management
- Bid placement and validation
- Clearing price calculation
- Settlement and credit transfers

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Token Standard**: Custom energy credit tokens
- **Settlement**: Automated on-chain execution

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Stacks wallet for testing

### Installation

```bash
# Clone the repository
git clone https://github.com/Annielily2000annie/green-energy-auction-house.git

# Navigate to project directory
cd green-energy-auction-house

# Install dependencies
npm install

# Run tests
npm test
```

### Development

```bash
# Check contract syntax
clarinet check

# Run Clarinet console
clarinet console

# Deploy to devnet
clarinet integrate
```

## Use Cases

1. **Residential Solar Sellers**: Homeowners with rooftop solar can monetize excess production
2. **Wind Farm Operators**: Small wind installations can access wholesale markets
3. **Green Energy Buyers**: Companies meeting sustainability goals can purchase verified credits
4. **Energy Traders**: Speculators can participate in the renewable energy market

## Benefits

- **Transparency**: All transactions recorded on blockchain
- **Efficiency**: Automated settlement reduces overhead
- **Accessibility**: Low barriers to entry for small producers
- **Fair Pricing**: Market-driven price discovery
- **Decentralization**: No central authority controlling the market

## Security

- Immutable smart contract logic
- Escrow protection for bidders
- Validated energy credit minting
- Permissioned credit creation

## Future Enhancements

- Multi-auction support with different energy types
- Time-of-day pricing mechanisms
- Integration with IoT smart meters
- Cross-chain credit portability
- Reputation system for sellers

## License

MIT License

## Contact

For questions and support, please open an issue on GitHub.

---

**Note**: This is a demonstration project for blockchain-based renewable energy trading. Always consult with legal and regulatory experts before deploying production energy trading systems.
