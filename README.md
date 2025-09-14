# VibeOnStacks: Youth Mental‑Health Registry

VibeOnStacks is a production‑ready **youth mental‑health crisis centre** application built for the Stacks hackathon.  It implements a secure, on‑chain registry that stores *only anonymised metadata* associated with crisis resources such as hotlines, counsellor availability and other useful links.  The goal is to empower participants to build compassionate applications on Bitcoin by leveraging Stacks and Clarity smart contracts.

This repository contains everything you need to understand, test and deploy the registry contract.  It adheres to the recommended hackathon project structure: Clarity contracts live in `contracts/`, TypeScript tests in `tests/`, deployment helpers in `scripts/` and comprehensive documentation in `docs/`.

## Features

- **Ownership semantics:** each key in the registry is owned by the principal that created it.  Owners can update, transfer or delete their keys.
- **Moderation and freeze controls:** administrators may grant moderator privileges to trusted accounts.  Moderators can freeze and unfreeze keys, preventing updates until an investigation is complete.
- **Pause switch:** the administrator can pause all new entries in emergencies without affecting existing records.
- **Versioning:** every update increments a version counter so that off‑chain services can track changes over time.
- **Pagination helpers:** built‑in functions allow callers to iterate through an owner’s keys by index.  This pattern makes it easy to build UIs without running into Clarity’s response size limits.
- **Event printing:** the contract emits `print` events for create, update, transfer, delete and freeze actions, enabling off‑chain indexers to react to changes.
- **Strict input validation:** keys are limited to 64 ASCII characters and values to 256 characters.  Validation helpers return meaningful error codes for easier debugging.

## Project Structure

```text
hackathon_project/
├── contracts/                 # Clarity smart contracts
│   ├── main-contract.clar     # Registry implementation
│   ├── helper-contract.clar   # Trait and proxy helpers
│   └── hello-world.clar       # Simple example contract
├── docs/                      # Detailed documentation
│   ├── CONTRACT_GUIDE.md      # Specification of each function
│   ├── DEPLOYMENT.md          # Step‑by‑step deployment guide
│   └── SECURITY.md            # Security considerations
├── scripts/                   # Deployment and initialisation scripts
│   ├── deploy-testnet.ts      # Example testnet deploy helper
│   ├── deploy-mainnet.ts      # Example mainnet deploy helper
│   └── initialize-contracts.ts# Script to call initialisation functions
├── tests/                     # Unit and integration tests (Vitest)
│   ├── main-contract_test.ts
│   ├── helper-contract_test.ts
│   ├── hello-world.test.ts
│   └── integration_test.ts
├── Clarinet.toml              # Project manifest for Clarinet
├── package.json               # NPM configuration and scripts
├── tsconfig.json              # TypeScript compiler options
└── vitest.config.js           # Test runner configuration
```

## Installation

1. **Install Clarinet.** Follow the instructions on the [Hiro Docs](https://docs.hiro.so/clarity/clarinet/overview) to install the Clarinet CLI.
2. **Install Node dependencies.** Ensure you have Node.js ≥18 installed, then run:

   ```bash
   cd hackathon_project
   npm install
   ```

3. **Run tests.** To verify that the contracts behave as expected, run:

   ```bash
   npm test
   ```

   This uses Vitest and the Clarinet SDK to spin up a local simnet and execute the unit and integration tests.

## Usage

### Developing locally

During development you can interact with the contracts on a devnet using Clarinet’s built‑in devnet:

```bash
clarinet devnet start
```

This command compiles and deploys all contracts defined in `Clarinet.toml` to a local blockchain.  You can then use the Clarinet console to call functions and inspect state.

### Deploying to testnet or mainnet

Detailed deployment instructions are in `docs/DEPLOYMENT.md`.  In short, you can either:

- Use the provided scripts in the `scripts/` folder (e.g. `npm run deploy:testnet`) to compile and broadcast deployment transactions using Node and the Stacks JS libraries; or
- Generate and apply deployment plans directly via Clarinet:

  ```bash
  clarinet deployments generate --testnet
  clarinet deployments apply --testnet
  ```

After deployment you can call contract functions using the Stacks CLI or your own front‑end.  See the deployment guide for example commands.

### Initialising contracts

The registry does not require explicit initialisation: by default the deployer is the administrator.  However, if you wish to transfer admin rights to a different address, call the `initialize` function after deployment.  A helper script in `scripts/initialize-contracts.ts` demonstrates how to do this.

## Contributing

This project is intended as an educational example and hackathon entry.  Feel free to fork it, extend its functionality or adapt it to your own use case.  If you identify any bugs or security issues, please raise an issue or submit a pull request.

## License

This repository is released under the [MIT License](https://opensource.org/license/mit/).  See the `LICENSE` file for details.