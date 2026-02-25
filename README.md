# Staging-Environment-Works-In-Prod-Doesnt

A Clarity smart contract system investigating the quantum phenomenon where code behaves differently in identical environments.

## Overview

This project implements two complementary smart contracts that track and archive the mysterious cases where staging and production environments produce different results despite being supposedly identical. The system provides tools for developers to document environment discrepancies, track debugging sessions, and maintain a historical record of deployment confidence followed by immediate rollbacks.

## Smart Contracts

### 1. environment-variable-scavenger-hunt
This contract manages the tracking of hours spent discovering missing environment variables that staging environments had but production didn't. It provides functionality for:
- Recording debugging sessions and time spent
- Tracking which environment variables were missing
- Maintaining a leaderboard of longest debugging sessions
- Calculating total hours lost to environment variable issues
- Documenting resolution strategies

### 2. it-works-on-staging-famous-last-words
This contract archives confident deployments followed by immediate rollbacks. Features include:
- Recording deployment attempts with confidence levels
- Tracking time-to-rollback metrics
- Maintaining a history of famous last words before deployments
- Storing root cause analysis for each incident
- Generating statistics on deployment success rates

## Key Features

- **Immutable Record Keeping**: All incidents are permanently recorded on the blockchain
- **Statistical Analysis**: Built-in functions to calculate averages, totals, and trends
- **Developer Attribution**: Track which developers experienced which issues
- **Time Tracking**: Precise measurement of debugging and incident resolution times
- **Historical Archive**: Never lose lessons learned from past incidents

## Technology Stack

- **Language**: Clarity (Smart Contract Language for Stacks Blockchain)
- **Development Framework**: Clarinet
- **Testing**: Clarinet's built-in testing tools
- **Blockchain**: Stacks

## Project Structure

```
Staging-Environment-Works-In-Prod-Doesnt/
├── contracts/
│   ├── environment-variable-scavenger-hunt.clar
│   └── it-works-on-staging-famous-last-words.clar
├── tests/
│   ├── environment-variable-scavenger-hunt.test.ts
│   └── it-works-on-staging-famous-last-words.test.ts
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

- [Clarinet](https://github.com/hirosystems/clarinet) - Install the latest version
- Node.js (v16 or higher)
- Git

### Installation

1. Clone the repository:
```bash
git clone https://github.com/khadijamaibeza-cyber/Staging-Environment-Works-In-Prod-Doesnt.git
cd Staging-Environment-Works-In-Prod-Doesnt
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

## Usage Examples

### Recording a Debugging Session
```clarity
(contract-call? .environment-variable-scavenger-hunt record-session 
    u8 
    "DATABASE_URL" 
    "Added to production secrets manager")
```

### Archiving a Rollback
```clarity
(contract-call? .it-works-on-staging-famous-last-words record-deployment
    "Totally stable, ship it!"
    u15
    "CORS headers missing in prod nginx config")
```

## Testing

The project includes comprehensive unit tests for all contract functions. Run the test suite with:

```bash
clarinet test
```

## Deployment

### Devnet (Local)
```bash
clarinet integrate
```

### Testnet
Configure your deployment settings in `settings/Testnet.toml` and deploy using Clarinet.

### Mainnet
Configure your deployment settings in `settings/Mainnet.toml`. Always test thoroughly on testnet before mainnet deployment.

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Security Considerations

- All functions include proper access control checks
- Input validation is performed on all user-supplied data
- No cross-contract calls to minimize attack surface
- Read-only functions are properly marked to prevent state changes

## License

This project is licensed under the MIT License.

## Acknowledgments

Inspired by every developer who has ever said "but it works on my machine!" or "staging was fine!"

## Contact

- GitHub: [@khadijamaibeza-cyber](https://github.com/khadijamaibeza-cyber)
- Project Link: [https://github.com/khadijamaibeza-cyber/Staging-Environment-Works-In-Prod-Doesnt](https://github.com/khadijamaibeza-cyber/Staging-Environment-Works-In-Prod-Doesnt)

---

*Remember: The best debugging tool is still `console.log()` - and checking your environment variables twice.*
