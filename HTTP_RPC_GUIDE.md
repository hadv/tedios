# HTTP JSON-RPC Server Guide

## Overview

The Helios Multi-Consensus Client can be exposed as an **HTTP JSON-RPC server**, allowing **any programming language** to access Ethereum data with 2/3 majority consensus validation.

```
┌─────────────┐
│ Go Client   │──┐
└─────────────┘  │
                 │    ┌──────────────────────────────┐
┌─────────────┐  │    │  Helios Multi-Consensus      │
│ JS Client   │──┼───▶│  JSON-RPC Server             │
└─────────────┘  │    │  (OCaml)                     │
                 │    └──────────────────────────────┘
┌─────────────┐  │              │
│ Python      │──┘              │ 2/3 Consensus
└─────────────┘                 ▼
                    ┌─────────────────────────┐
                    │ Node 1  Node 2  Node 3  │
                    │ (Parallel Queries)      │
                    └─────────────────────────┘
```

## Architecture

### Server Side (OCaml)

1. **HTTP Server** - Listens on port 8545 (default Ethereum RPC port)
2. **JSON-RPC Parser** - Parses incoming JSON-RPC 2.0 requests
3. **Method Dispatcher** - Routes to appropriate RPC method
4. **Multi-Consensus Client** - Executes with 2/3 majority validation
5. **JSON-RPC Response** - Returns result or error

### Client Side (Any Language)

Clients make standard HTTP POST requests with JSON-RPC 2.0 format:

```json
{
  "jsonrpc": "2.0",
  "method": "eth_blockNumber",
  "params": [],
  "id": 1
}
```

Response:
```json
{
  "jsonrpc": "2.0",
  "result": "0x11a4c47",
  "id": 1
}
```

## Starting the Server

### 1. Configure Endpoints

Edit `server/main.ml` to set your consensus RPC endpoints:

```ocaml
let endpoints = [
  { url = "https://eth-mainnet.g.alchemy.com/v2/YOUR_KEY_1"; 
    name = "alchemy-1"; 
    timeout = 10.0 };
  { url = "https://eth-mainnet.g.alchemy.com/v2/YOUR_KEY_2"; 
    name = "alchemy-2"; 
    timeout = 10.0 };
  { url = "https://mainnet.infura.io/v3/YOUR_KEY_3"; 
    name = "infura"; 
    timeout = 10.0 };
]
```

### 2. Build and Run

```bash
# Build the server
dune build server/main.exe

# Run the server
dune exec server/main.exe
```

The server will start on `http://localhost:8545`

### 3. Verify It's Running

```bash
curl -X POST -H "Content-Type: application/json" \
  --data '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}' \
  http://localhost:8545
```

## Client Examples

### JavaScript (Web3.js)

```javascript
const Web3 = require('web3');
const web3 = new Web3('http://localhost:8545');

// All calls go through 2/3 consensus!
const blockNumber = await web3.eth.getBlockNumber();
const balance = await web3.eth.getBalance('0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb');
```

**Setup:**
```bash
cd clients/javascript
npm install
npm start
```

### JavaScript (ethers.js)

```javascript
const { ethers } = require('ethers');
const provider = new ethers.JsonRpcProvider('http://localhost:8545');

// All calls go through 2/3 consensus!
const blockNumber = await provider.getBlockNumber();
const balance = await provider.getBalance('0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb');
```

### JavaScript (Raw Fetch)

```javascript
async function rpcCall(method, params = []) {
  const response = await fetch('http://localhost:8545', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      jsonrpc: '2.0',
      method: method,
      params: params,
      id: 1
    })
  });
  return (await response.json()).result;
}

// All calls go through 2/3 consensus!
const blockNumber = await rpcCall('eth_blockNumber');
const balance = await rpcCall('eth_getBalance', ['0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb', 'latest']);
```

### Go (go-ethereum)

```go
import "github.com/ethereum/go-ethereum/ethclient"

client, err := ethclient.Dial("http://localhost:8545")
if err != nil {
    log.Fatal(err)
}

// All calls go through 2/3 consensus!
blockNumber, err := client.BlockNumber(context.Background())
balance, err := client.BalanceAt(context.Background(), address, nil)
```

**Setup:**
```bash
cd clients/go
go mod init helios-consensus-client-example
go get github.com/ethereum/go-ethereum@latest
go run example.go
```

### Python (web3.py)

```python
from web3 import Web3

w3 = Web3(Web3.HTTPProvider('http://localhost:8545'))

# All calls go through 2/3 consensus!
block_number = w3.eth.block_number
balance = w3.eth.get_balance('0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb')
```

**Setup:**
```bash
pip install web3
python example.py
```

### Rust (ethers-rs)

```rust
use ethers::providers::{Provider, Http};

let provider = Provider::<Http>::try_from("http://localhost:8545")?;

// All calls go through 2/3 consensus!
let block_number = provider.get_block_number().await?;
let balance = provider.get_balance(address, None).await?;
```

### cURL (Command Line)

```bash
# Get block number
curl -X POST -H "Content-Type: application/json" \
  --data '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}' \
  http://localhost:8545

# Get balance
curl -X POST -H "Content-Type: application/json" \
  --data '{"jsonrpc":"2.0","method":"eth_getBalance","params":["0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb","latest"],"id":1}' \
  http://localhost:8545

# Get gas price
curl -X POST -H "Content-Type: application/json" \
  --data '{"jsonrpc":"2.0","method":"eth_gasPrice","params":[],"id":1}' \
  http://localhost:8545
```

## Supported RPC Methods

All standard Ethereum JSON-RPC methods are supported with 2/3 consensus:

### Account Methods
- `eth_getBalance` - Get account balance
- `eth_getTransactionCount` - Get nonce
- `eth_getCode` - Get contract bytecode
- `eth_getStorageAt` - Get storage value

### Transaction Methods
- `eth_call` - Execute call
- `eth_estimateGas` - Estimate gas
- `eth_sendRawTransaction` - Send transaction
- `eth_getTransactionReceipt` - Get receipt
- `eth_getTransactionByHash` - Get transaction
- `eth_getTransactionByBlockHashAndIndex`
- `eth_getTransactionByBlockNumberAndIndex`

### Block Methods
- `eth_getBlockByNumber` - Get block by number
- `eth_getBlockByHash` - Get block by hash
- `eth_getBlockReceipts` - Get all receipts
- `eth_getBlockTransactionCountByHash`
- `eth_getBlockTransactionCountByNumber`
- `eth_blockNumber` - Get current block

### Gas & Fee Methods
- `eth_gasPrice` - Get gas price
- `eth_maxPriorityFeePerGas` - Get priority fee
- `eth_blobBaseFee` - Get blob base fee

### Chain Info Methods
- `eth_chainId` - Get chain ID
- `eth_syncing` - Get sync status
- `eth_coinbase` - Get coinbase
- `web3_clientVersion` - Get client version

### Log & Filter Methods
- `eth_getLogs` - Get logs
- `eth_newFilter` - Create filter
- `eth_newBlockFilter` - Create block filter
- `eth_newPendingTransactionFilter`
- `eth_getFilterChanges` - Get filter changes
- `eth_getFilterLogs` - Get filter logs

### Proof Methods
- `eth_getProof` - Get Merkle proof

**Total: 30+ methods** - Full Ethereum JSON-RPC compatibility!

## Security Features

### 2/3 Majority Consensus

Every RPC call is executed on multiple nodes in parallel:

1. **Query 3+ nodes** simultaneously
2. **Collect responses** (Success/Failure/Timeout)
3. **Validate consensus**:
   - ≥2/3 nodes must respond successfully
   - ≥2/3 successful responses must agree
4. **Return result** or error with statistics

### Byzantine Fault Tolerance

- Tolerates up to **1/3 malicious or faulty nodes**
- No single point of trust
- Transparent validation process

### Example Consensus Flow

```
Client Request: eth_getBalance(0x742d..., latest)
                        ↓
        ┌───────────────┼───────────────┐
        ▼               ▼               ▼
    Node 1          Node 2          Node 3
    (Alchemy)       (Alchemy)       (Infura)
        │               │               │
    Success         Success         Success
    1.5 ETH         1.5 ETH         1.5 ETH
        │               │               │
        └───────────────┼───────────────┘
                        ▼
            Consensus Validation
            - 3/3 responded (100%)
            - 3/3 agree (100%)
                        ▼
            Result: 1.5 ETH ✅
```

## Production Deployment

### Requirements

```bash
# Install OCaml dependencies
opam install lwt cohttp-lwt-unix yojson

# Build server
dune build server/main.exe
```

### Configuration

1. **Set consensus endpoints** in `server/main.ml`
2. **Configure port** (default: 8545)
3. **Set timeouts** per endpoint
4. **Configure logging** (optional)

### Running in Production

```bash
# Run directly
dune exec server/main.exe

# Or build and run binary
dune build server/main.exe
./_build/default/server/main.exe

# Run as systemd service (Linux)
sudo systemctl start helios-consensus-server

# Run with Docker
docker run -p 8545:8545 helios-consensus-server
```

### Monitoring

The server provides consensus statistics for each request:
- Total nodes queried
- Successful responses
- Failed responses
- Timeout responses
- Consensus achieved (yes/no)
- Agreement ratio (0.0 - 1.0)

## Performance

| Metric | Value |
|--------|-------|
| Latency | ~max(node_latencies) + 50ms |
| Throughput | Limited by slowest node |
| Concurrent Requests | Unlimited (async) |
| Memory | ~10MB base + per-request |

## Comparison with Standard RPC

| Feature | Standard RPC | Helios Multi-Consensus |
|---------|-------------|------------------------|
| Trust Model | Single endpoint | 2/3 majority |
| Fault Tolerance | None | Byzantine (1/3) |
| Execution | Single node | Parallel (3+ nodes) |
| Validation | None | Automatic consensus |
| API | Standard | 100% compatible |

## Troubleshooting

### Server won't start
- Check port 8545 is not in use: `lsof -i :8545`
- Verify endpoints are accessible
- Check OCaml dependencies installed

### Clients can't connect
- Verify server is running: `curl http://localhost:8545`
- Check firewall settings
- Ensure correct URL in client code

### Consensus failures
- Check at least 3 endpoints configured
- Verify endpoints are responsive
- Increase timeout values
- Check endpoint API keys are valid

## Next Steps

1. ✅ **Start the server** with your consensus endpoints
2. ✅ **Test with cURL** to verify it's working
3. ✅ **Connect your client** (Go, JS, Python, etc.)
4. ✅ **Monitor consensus** statistics
5. ✅ **Deploy to production** with proper configuration

All your existing Ethereum client code will work unchanged - just point it to `http://localhost:8545` and get automatic 2/3 consensus validation! 🎉

