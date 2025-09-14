/*
 * Helper script to call the `initialize` function on the main registry
 * contract.  Use this script after deploying the contract if you wish to
 * transfer administrator privileges from the deployer to a different
 * principal.  By default the deployer becomes the admin, so running this
 * script is optional.
 *
 * Usage:
 *   MNEMONIC="..." CONTRACT_ADDRESS="SPXYZ..." npx ts-node scripts/initialize-contracts.ts
 */

import { StacksMainnet, StacksTestnet } from '@stacks/network';
import {
  callReadOnlyFunction,
  makeContractCall,
  broadcastTransaction,
  AnchorMode,
  PostConditionMode,
  standardPrincipalCV,
} from '@stacks/transactions';
import { resolveMnemonic, getKeypairs } from '@hirosystems/clarinet-sdk';

async function initialize(
  contractAddress: string,
  networkType: 'testnet' | 'mainnet',
  newAdmin?: string,
) {
  const mnemonic = process.env.MNEMONIC;
  const privateKey = process.env.PRIVATE_KEY;
  if (!mnemonic && !privateKey) {
    throw new Error('Define MNEMONIC or PRIVATE_KEY in your environment to call functions.');
  }
  let key: string;
  if (mnemonic) {
    const keypairs = await getKeypairs(await resolveMnemonic(mnemonic));
    key = keypairs.stxPrivateKey;
  } else {
    key = privateKey!;
  }
  const network = networkType === 'mainnet' ? new StacksMainnet() : new StacksTestnet();
  // build call to initialize.  If a newAdmin principal is provided, use that account to call
  const tx = await makeContractCall({
    contractAddress,
    contractName: 'main-contract',
    functionName: 'initialize',
    functionArgs: [],
    senderKey: key,
    network,
    anchorMode: AnchorMode.Any,
    postConditionMode: PostConditionMode.Deny,
  });
  const response = await broadcastTransaction(tx, network);
  console.log('initialize transaction response:', response);
}

async function main() {
  const addr = process.env.CONTRACT_ADDRESS;
  if (!addr) {
    throw new Error('Set CONTRACT_ADDRESS environment variable to the deployed contract address.');
  }
  const networkType = (process.env.NETWORK || 'testnet') as 'testnet' | 'mainnet';
  await initialize(addr, networkType);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});