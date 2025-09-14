/*
 * Example deployment script for the Stacks testnet.
 *
 * This script uses the Stacks.js libraries to compile and deploy the
 * contracts contained in the `contracts/` directory.  You must provide
 * a mnemonic or private key with sufficient testnet STX in order to sign
 * the deployment transactions.  See docs/DEPLOYMENT.md for a simpler
 * approach using Clarinet’s deployment plans if you prefer not to write
 * scripts.
 */

import fs from 'fs';
import { StacksTestnet, StacksMainnet } from '@stacks/network';
import {
  makeContractDeploy,
  broadcastTransaction,
  AnchorMode,
  PostConditionMode,
} from '@stacks/transactions';
import { resolveMnemonic, getKeypairs } from '@hirosystems/clarinet-sdk';

async function deployContract(
  contractName: string,
  filePath: string,
  network: StacksTestnet,
  senderPrivateKey: string,
): Promise<void> {
  const codeBody = fs.readFileSync(filePath).toString();
  const tx = await makeContractDeploy({
    contractName,
    codeBody,
    senderKey: senderPrivateKey,
    network,
    anchorMode: AnchorMode.Any,
    postConditionMode: PostConditionMode.Allow,
  });
  const response = await broadcastTransaction(tx, network);
  console.log(`${contractName} deployment response:`, response);
}

async function main() {
  // Load deployment key from environment variables.  Define either MNEMONIC or PRIVATE_KEY.
  const mnemonic = process.env.MNEMONIC;
  const privateKey = process.env.PRIVATE_KEY;
  if (!mnemonic && !privateKey) {
    throw new Error('Define MNEMONIC or PRIVATE_KEY in your environment to deploy.');
  }
  let key: string;
  if (mnemonic) {
    const keypairs = await getKeypairs(await resolveMnemonic(mnemonic));
    key = keypairs.stxPrivateKey;
  } else {
    key = privateKey!;
  }
  const network = new StacksTestnet();

  await deployContract('main-contract', 'contracts/main-contract.clar', network, key);
  await deployContract('helper-contract', 'contracts/helper-contract.clar', network, key);
  await deployContract('hello-world', 'contracts/hello-world.clar', network, key);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});