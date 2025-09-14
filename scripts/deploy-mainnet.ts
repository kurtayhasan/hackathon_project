/*
 * Example deployment script for the Stacks mainnet.
 *
 * Warning: deploying to mainnet is irreversible and incurs STX fees.
 * Ensure you have thoroughly audited your contracts before running this
 * script.  You must set either MNEMONIC or PRIVATE_KEY in your
 * environment to sign transactions.
 */

import fs from 'fs';
import { StacksMainnet } from '@stacks/network';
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
  network: StacksMainnet,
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
  const network = new StacksMainnet();
  await deployContract('main-contract', 'contracts/main-contract.clar', network, key);
  await deployContract('helper-contract', 'contracts/helper-contract.clar', network, key);
  await deployContract('hello-world', 'contracts/hello-world.clar', network, key);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});