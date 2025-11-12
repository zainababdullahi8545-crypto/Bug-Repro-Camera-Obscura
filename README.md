# Bug-Repro-Camera-Obscura

Makes every bug disappear when a dev looks at it

## Overview

Bug-Repro-Camera-Obscura is a smart contract system designed to capture and manage elusive software bugs that exhibit observer-dependent behavior. This system provides tools to faithfully replicate problematic states and freeze time-sensitive bugs for proper investigation.

## Description

The Bug-Repro-Camera-Obscura system addresses the infamous "works on my machine" problem and Heisenbugs - those bugs that change behavior or disappear when you try to observe them. By leveraging blockchain immutability and Clarity smart contracts, this system creates permanent records of bug states and environmental conditions.

## Smart Contracts

### 1. works-on-my-machine-emulator

Faithfully replicates the unhelpful state that causes the notorious "works on my machine" scenarios. This contract captures environmental conditions, configuration states, and execution contexts to help developers reproduce issues consistently.

**Key Features:**
- Environment state capture and storage
- Machine configuration fingerprinting
- Execution context replication
- Immutable bug reproduction records

### 2. heisenbug-time-freezer

Captures bugs only while the log level is INFO. This contract specializes in detecting and freezing time-sensitive bugs that appear under specific logging conditions or observation states.

**Key Features:**
- Log-level state tracking
- Temporal bug state freezing
- Observer effect mitigation
- Debugging context preservation

## Technical Stack

- **Language:** Clarity
- **Blockchain:** Stacks
- **Development Tool:** Clarinet
- **Testing Framework:** Vitest

## Project Structure

```
Bug-Repro-Camera-Obscura/
├── contracts/
│   ├── works-on-my-machine-emulator.clar
│   └── heisenbug-time-freezer.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Node.js and npm
- Git

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd Bug-Repro-Camera-Obscura
```

2. Install dependencies:
```bash
npm install
```

### Development

Check contract syntax:
```bash
clarinet check
```

Run tests:
```bash
clarinet test
```

Open Clarinet console:
```bash
clarinet console
```

## Usage

### works-on-my-machine-emulator

This contract allows developers to:
1. Register their machine environment state
2. Record bug reproduction scenarios
3. Share immutable bug states with team members
4. Compare environmental differences across machines

### heisenbug-time-freezer

This contract enables:
1. Capturing bugs that appear under specific log levels
2. Creating frozen snapshots of bug states
3. Analyzing observer-dependent bugs
4. Preserving debugging contexts for later analysis

## Contributing

Contributions are welcome! Please follow the standard GitHub flow:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Submit a pull request

## License

This project is open source and available under the MIT License.

## Support

For issues, questions, or contributions, please open an issue in the GitHub repository.

## Acknowledgments

Special thanks to all developers who've struggled with "works on my machine" bugs and Heisenbugs - this tool is for you.
