# Bug-Repro-Camera-Obscura

> Makes every bug disappear when a dev looks at it

## Overview

Bug-Repro-Camera-Obscura is a blockchain-based debugging assistance system built on the Stacks blockchain using Clarity smart contracts. This project provides decentralized bug tracking and reproduction mechanisms that capture elusive bugs in their natural habitat before they vanish under developer scrutiny.

## Motivation

Every developer has encountered the frustrating phenomenon where bugs mysteriously disappear the moment they attempt to investigate them. This project addresses that challenge by implementing smart contracts that:

- Faithfully replicate production environments where bugs thrive
- Capture temporal bug states before observation alters their behavior
- Provide immutable, verifiable bug reproduction scenarios

## Architecture

The system consists of two core smart contracts:

### 1. works-on-my-machine-emulator

This contract manages environment configurations and state snapshots that allow developers to replicate the exact conditions under which bugs manifest. It maintains:

- Environment state hashes
- Configuration snapshots
- Reproduction success metrics
- Developer machine profiles

### 2. heisenbug-time-freezer

This contract specializes in capturing transient bugs that only appear under specific temporal conditions. It implements:

- Timestamp-based bug state logging
- Log level configuration tracking
- Bug observation windows
- Temporal bug metadata storage

## Features

- **Immutable Bug Records**: All bug states are stored on-chain, preventing the "it worked on my machine" syndrome
- **Decentralized Verification**: Multiple developers can verify bug reproduction independently
- **Temporal Tracking**: Precise timestamp recording for time-sensitive bugs
- **Environment Snapshots**: Complete state capture for faithful bug reproduction
- **Log Level Awareness**: Tracks bugs that only manifest at specific logging levels

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet integrated testing framework

## Getting Started

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) installed
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Bug-Repro-Camera-Obscura

# Install dependencies
npm install

# Check contract syntax
clarinet check
```

### Running Tests

```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/works-on-my-machine-emulator_test.ts
```

### Deployment

```bash
# Deploy to Devnet
clarinet integrate

# Deploy to Testnet (requires configuration)
clarinet deploy --testnet
```

## Contract Usage

### works-on-my-machine-emulator

```clarity
;; Submit an environment snapshot
(contract-call? .works-on-my-machine-emulator submit-environment env-hash config-data)

;; Verify reproduction attempt
(contract-call? .works-on-my-machine-emulator verify-reproduction bug-id success)

;; Query environment state
(contract-call? .works-on-my-machine-emulator get-environment env-id)
```

### heisenbug-time-freezer

```clarity
;; Capture bug state at specific timestamp
(contract-call? .heisenbug-time-freezer capture-bug-state bug-id log-level)

;; Retrieve temporal bug data
(contract-call? .heisenbug-time-freezer get-bug-state bug-id)

;; Query bugs by log level
(contract-call? .heisenbug-time-freezer get-bugs-by-log-level log-level)
```

## Development

### Project Structure

```
Bug-Repro-Camera-Obscura/
├── contracts/
│   ├── works-on-my-machine-emulator.clar
│   └── heisenbug-time-freezer.clar
├── tests/
│   ├── works-on-my-machine-emulator_test.ts
│   └── heisenbug-time-freezer_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

### Adding New Contracts

```bash
clarinet contract new <contract-name>
```

### Code Quality

Ensure all contracts pass syntax and type checking:

```bash
clarinet check
```

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Security Considerations

- All bug data stored on-chain is public and immutable
- Avoid storing sensitive production data or credentials
- Environment snapshots should be sanitized before submission
- Access control mechanisms are implemented for critical functions

## Roadmap

- [ ] Integration with popular bug tracking systems
- [ ] Enhanced privacy features for sensitive bug data
- [ ] Cross-chain bug verification
- [ ] Automated reproduction environment provisioning
- [ ] Machine learning integration for bug pattern recognition

## License

MIT License - see LICENSE file for details

## Contact

For questions, issues, or contributions, please open an issue on GitHub.

## Acknowledgments

Built with Clarinet and the Stacks ecosystem tools. Special thanks to the Clarity smart contract community for their continued support and innovation.
