# Deployment Guide

This guide explains how to deploy the registry contracts to the Stacks blockchain on both testnet and mainnet.  We assume you have already installed **Clarinet** for local testing and the **Stacks CLI** for broadcasting transactions.  If not, please see the [installation section of the README](../README.md#installation).

## 1. Configure deployment accounts

1. Create or import a Stacks wallet using [Hiro Wallet](https://hiro.so/wallet).  Record your secret key and STX address.
2. Fund your wallet with testnet STX.  You can get testnet tokens from the [Stacks faucet](https://faucet.stacks.chain.link/).
3. Add your wallet credentials to the Clarinet configuration if you want to deploy via Clarinet scripts.  Otherwise, you can broadcast transactions manually with the Stacks CLI.

## 2. Local testing with Clarinet

Before deploying to a public network, run the unit and integration tests locally:

```bash
clarinet test
clarinet check
```

If all tests pass and `clarinet check` reports no issues, your contracts are ready to deploy.

## 3. Deploy to testnet

You can deploy using the provided NPM script or manually with the Stacks CLI.

### 3.1 Using the provided script

The `scripts/deploy-testnet.ts` file contains a deployment helper.  Run it with:

```bash
npm run deploy:testnet
```

This script compiles your contracts, generates a transaction, signs it with your testnet keys and broadcasts it to the network.  It will print the transaction ID and eventual contract address.

### 3.2 Manual deployment via Stacks CLI

Alternatively, you can deploy manually:

1. Build the contract binaries:

   ```bash
   clarinet compile
   ```

2. Use the Stacks CLI to generate and broadcast the deployment transaction.  Replace `<CONTRACT-NAME>` and `<WALLET-ADDR>` accordingly:

   ```bash
   stx contract deploy <WALLET-ADDR> contracts/main-contract.clar --network testnet
   stx contract deploy <WALLET-ADDR> contracts/helper-contract.clar --network testnet
   stx contract deploy <WALLET-ADDR> contracts/hello-world.clar --network testnet
   ```

   Follow the prompts to sign with your wallet.  The CLI will print the transaction hashes.

3. Check your deployment on [testnet explorer](https://explorer.hiro.so/testnet) by searching for the contract address.

## 4. Deploy to mainnet

Deploying to mainnet follows the same procedure as testnet.  Ensure your wallet contains sufficient STX for fees and that you double‑check all code.  Use `--network mainnet` when calling the CLI:

```bash
stx contract deploy <WALLET-ADDR> contracts/main-contract.clar --network mainnet
```

Do not deploy to mainnet until you have thoroughly audited the contract and are confident in its security.

## 5. Post‑deployment interactions

Once the contracts are deployed, you can interact with them using the Stacks CLI, Hiro Wallet or your own frontend.  For example, to call `create-entry` on the registry:

```bash
stx contract call --network testnet <CONTRACT-ADDR>.main-contract create-entry '("hotline:region1" "tel:123-456")'
```

You can view state changes and events in the Explorer.  The print events emitted by the contract (e.g. `create-entry`, `update-entry`) will show up under the contract’s transactions.