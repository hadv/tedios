/**
 * JavaScript client example for Helios Multi-Consensus RPC Server
 * Works with Web3.js, ethers.js, or raw fetch
 */

// ============================================================================
// Example 1: Using Web3.js
// ============================================================================

const Web3 = require('web3');

async function exampleWeb3() {
  // Connect to your Helios multi-consensus server
  const web3 = new Web3('http://localhost:8545');
  
  console.log('=== Web3.js Example ===\n');
  
  // Get current block number (with 2/3 consensus)
  const blockNumber = await web3.eth.getBlockNumber();
  console.log('Current block:', blockNumber);
  
  // Get balance (with 2/3 consensus)
  const balance = await web3.eth.getBalance('0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb');
  console.log('Balance:', web3.utils.fromWei(balance, 'ether'), 'ETH');
  
  // Get transaction count (nonce)
  const nonce = await web3.eth.getTransactionCount('0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb');
  console.log('Nonce:', nonce);
  
  // Get gas price
  const gasPrice = await web3.eth.getGasPrice();
  console.log('Gas price:', web3.utils.fromWei(gasPrice, 'gwei'), 'gwei');
  
  // Get chain ID
  const chainId = await web3.eth.getChainId();
  console.log('Chain ID:', chainId);
  
  // Get block by number
  const block = await web3.eth.getBlock('latest');
  console.log('Latest block hash:', block.hash);
  console.log('Block timestamp:', new Date(block.timestamp * 1000).toISOString());
  
  // Call contract (read-only)
  const contractAddress = '0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48'; // USDC
  const balanceOfSelector = '0x70a08231'; // balanceOf(address)
  const paddedAddress = '0x000000000000000000000000742d35Cc6634C0532925a3b844Bc9e7595f0bEb';
  
  const result = await web3.eth.call({
    to: contractAddress,
    data: balanceOfSelector + paddedAddress.slice(2)
  });
  console.log('Contract call result:', result);
  
  // Estimate gas
  const gasEstimate = await web3.eth.estimateGas({
    to: '0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb',
    value: web3.utils.toWei('0.1', 'ether')
  });
  console.log('Gas estimate:', gasEstimate);
}

// ============================================================================
// Example 2: Using ethers.js
// ============================================================================

const { ethers } = require('ethers');

async function exampleEthers() {
  // Connect to your Helios multi-consensus server
  const provider = new ethers.JsonRpcProvider('http://localhost:8545');
  
  console.log('\n=== ethers.js Example ===\n');
  
  // Get current block number
  const blockNumber = await provider.getBlockNumber();
  console.log('Current block:', blockNumber);
  
  // Get balance
  const balance = await provider.getBalance('0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb');
  console.log('Balance:', ethers.formatEther(balance), 'ETH');
  
  // Get transaction count
  const nonce = await provider.getTransactionCount('0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb');
  console.log('Nonce:', nonce);
  
  // Get gas price
  const feeData = await provider.getFeeData();
  console.log('Gas price:', ethers.formatUnits(feeData.gasPrice, 'gwei'), 'gwei');
  console.log('Max priority fee:', ethers.formatUnits(feeData.maxPriorityFeePerGas, 'gwei'), 'gwei');
  
  // Get network info
  const network = await provider.getNetwork();
  console.log('Chain ID:', network.chainId);
  
  // Get block
  const block = await provider.getBlock('latest');
  console.log('Latest block hash:', block.hash);
  console.log('Block timestamp:', new Date(block.timestamp * 1000).toISOString());
  
  // Get transaction receipt
  const txHash = '0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef';
  try {
    const receipt = await provider.getTransactionReceipt(txHash);
    if (receipt) {
      console.log('Transaction status:', receipt.status === 1 ? 'Success' : 'Failed');
    }
  } catch (e) {
    console.log('Transaction not found (expected for example)');
  }
}

// ============================================================================
// Example 3: Using raw fetch (no dependencies)
// ============================================================================

async function exampleRawFetch() {
  const rpcUrl = 'http://localhost:8545';
  
  console.log('\n=== Raw Fetch Example ===\n');
  
  // Helper function to make JSON-RPC calls
  async function rpcCall(method, params = []) {
    const response = await fetch(rpcUrl, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        jsonrpc: '2.0',
        method: method,
        params: params,
        id: 1
      })
    });
    
    const data = await response.json();
    if (data.error) {
      throw new Error(data.error.message);
    }
    return data.result;
  }
  
  // Get block number
  const blockNumber = await rpcCall('eth_blockNumber');
  console.log('Current block:', parseInt(blockNumber, 16));
  
  // Get balance
  const balance = await rpcCall('eth_getBalance', [
    '0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb',
    'latest'
  ]);
  console.log('Balance (hex):', balance);
  console.log('Balance (wei):', parseInt(balance, 16));
  
  // Get gas price
  const gasPrice = await rpcCall('eth_gasPrice');
  console.log('Gas price (hex):', gasPrice);
  console.log('Gas price (wei):', parseInt(gasPrice, 16));
  
  // Get chain ID
  const chainId = await rpcCall('eth_chainId');
  console.log('Chain ID:', parseInt(chainId, 16));
  
  // Get block by number
  const block = await rpcCall('eth_getBlockByNumber', ['latest', false]);
  console.log('Latest block:', block);
  
  // Get transaction count
  const nonce = await rpcCall('eth_getTransactionCount', [
    '0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb',
    'latest'
  ]);
  console.log('Nonce:', parseInt(nonce, 16));
  
  // Call contract
  const callResult = await rpcCall('eth_call', [
    {
      to: '0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48',
      data: '0x70a08231000000000000000000000000742d35Cc6634C0532925a3b844Bc9e7595f0bEb'
    },
    'latest'
  ]);
  console.log('Contract call result:', callResult);
  
  // Estimate gas
  const gasEstimate = await rpcCall('eth_estimateGas', [
    {
      to: '0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb',
      value: '0x16345785d8a0000' // 0.1 ETH in hex
    }
  ]);
  console.log('Gas estimate:', parseInt(gasEstimate, 16));
}

// ============================================================================
// Example 4: Browser usage (vanilla JavaScript)
// ============================================================================

// Copy this into browser console or HTML file:
/*
<script>
async function connectToHelios() {
  const rpcUrl = 'http://localhost:8545';
  
  // Get block number
  const response = await fetch(rpcUrl, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      jsonrpc: '2.0',
      method: 'eth_blockNumber',
      params: [],
      id: 1
    })
  });
  
  const data = await response.json();
  console.log('Current block:', parseInt(data.result, 16));
}

connectToHelios();
</script>
*/

// ============================================================================
// Run examples
// ============================================================================

async function main() {
  console.log('Helios Multi-Consensus Client Examples\n');
  console.log('All requests go through 2/3 majority consensus validation!\n');
  console.log('Make sure the server is running on http://localhost:8545\n');
  
  try {
    // Uncomment the example you want to run:
    
    // await exampleWeb3();
    // await exampleEthers();
    await exampleRawFetch();
    
  } catch (error) {
    console.error('Error:', error.message);
    console.log('\nMake sure the Helios multi-consensus server is running:');
    console.log('  dune exec server/main.exe');
  }
}

// Run if called directly
if (require.main === module) {
  main();
}

module.exports = { exampleWeb3, exampleEthers, exampleRawFetch };

