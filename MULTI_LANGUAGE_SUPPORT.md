# Multi-Language Client Support

## Overview

The Helios Multi-Consensus Client can be used from **any programming language** via the HTTP JSON-RPC server. This provides 2/3 majority consensus validation for all Ethereum RPC calls, regardless of the client language.

## Architecture

```
┌──────────────────────────────────────────────────────────────┐
│                    Client Applications                        │
│                                                               │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐          │
│  │ JavaScript  │  │     Go      │  │   Python    │  ...     │
│  │  (Web3.js)  │  │(go-ethereum)│  │  (web3.py)  │          │
│  └──────┬──────┘  └──────┬──────┘  └──────┬──────┘          │
│         │                │                │                  │
└─────────┼────────────────┼────────────────┼──────────────────┘
          │                │                │
          └────────────────┼────────────────┘
                           │
                  HTTP JSON-RPC (Port 8545)
                           │
          ┌────────────────▼────────────────┐
          │  Helios Multi-Consensus Server  │
          │         (OCaml/Lwt)             │
          └────────────────┬────────────────┘
                           │
          ┌────────────────┼────────────────┐
          │                │                │
          ▼                ▼                ▼
      Node 1           Node 2           Node 3
    (Alchemy)        (Alchemy)        (Infura)
          │                │                │
          └────────────────┼────────────────┘
                           │
                    2/3 Consensus
                           │
                      ✅ Result
```

## Supported Languages

### ✅ JavaScript/TypeScript

**Libraries:**
- Web3.js
- ethers.js
- Raw fetch/axios

**Example:**
```javascript
const Web3 = require('web3');
const web3 = new Web3('http://localhost:8545');

// All calls validated by 2/3 consensus
const balance = await web3.eth.getBalance('0x742d35Cc...');
const blockNumber = await web3.eth.getBlockNumber();
```

**Files:**
- `clients/javascript/example.js` - Complete examples
- `clients/javascript/package.json` - Dependencies

### ✅ Go

**Libraries:**
- go-ethereum (geth)
- Raw RPC client

**Example:**
```go
import "github.com/ethereum/go-ethereum/ethclient"

client, _ := ethclient.Dial("http://localhost:8545")

// All calls validated by 2/3 consensus
balance, _ := client.BalanceAt(ctx, address, nil)
blockNumber, _ := client.BlockNumber(ctx)
```

**Files:**
- `clients/go/example.go` - Complete examples
- `clients/go/go.mod` - Dependencies

### ✅ Python

**Libraries:**
- web3.py
- Raw requests

**Example:**
```python
from web3 import Web3

w3 = Web3(Web3.HTTPProvider('http://localhost:8545'))

# All calls validated by 2/3 consensus
balance = w3.eth.get_balance('0x742d35Cc...')
block_number = w3.eth.block_number
```

**Files:**
- `clients/python/example.py` - Complete examples
- `clients/python/requirements.txt` - Dependencies

### ✅ Rust

**Libraries:**
- ethers-rs
- web3-rs

**Example:**
```rust
use ethers::providers::{Provider, Http};

let provider = Provider::<Http>::try_from("http://localhost:8545")?;

// All calls validated by 2/3 consensus
let balance = provider.get_balance(address, None).await?;
let block_number = provider.get_block_number().await?;
```

### ✅ Any Language with HTTP

**Using cURL:**
```bash
curl -X POST -H "Content-Type: application/json" \
  --data '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}' \
  http://localhost:8545
```

**Response:**
```json
{
  "jsonrpc": "2.0",
  "result": "0x11a4c47",
  "id": 1
}
```

## Quick Start

### 1. Start the Server

```bash
# Configure consensus endpoints in server/main.ml
dune exec server/main.exe
```

Server starts on `http://localhost:8545`

### 2. Use from Your Language

**JavaScript:**
```bash
cd clients/javascript
npm install
npm start
```

**Go:**
```bash
cd clients/go
go mod tidy
go run example.go
```

**Python:**
```bash
cd clients/python
pip install -r requirements.txt
python example.py
```

## Supported RPC Methods

All standard Ethereum JSON-RPC methods (30+):

### Account Methods
- `eth_getBalance`
- `eth_getTransactionCount`
- `eth_getCode`
- `eth_getStorageAt`

### Transaction Methods
- `eth_call`
- `eth_estimateGas`
- `eth_sendRawTransaction`
- `eth_getTransactionReceipt`
- `eth_getTransactionByHash`
- And more...

### Block Methods
- `eth_getBlockByNumber`
- `eth_getBlockByHash`
- `eth_blockNumber`
- `eth_getBlockReceipts`
- And more...

### Gas & Fee Methods
- `eth_gasPrice`
- `eth_maxPriorityFeePerGas`
- `eth_blobBaseFee`

### Chain Info
- `eth_chainId`
- `eth_syncing`
- `web3_clientVersion`

### Logs & Filters
- `eth_getLogs`
- `eth_newFilter`
- `eth_getFilterChanges`
- And more...

**See [RPC_API.md](RPC_API.md) for complete API reference.**

## Benefits

### 🔒 Security
- **No Single Point of Trust**: Queries 3+ nodes in parallel
- **Byzantine Fault Tolerance**: Tolerates up to 1/3 malicious nodes
- **Automatic Validation**: 2/3 majority required for all responses

### 🚀 Performance
- **Parallel Execution**: All nodes queried simultaneously
- **Low Latency**: max(node_latencies), not sum(node_latencies)
- **Async I/O**: Non-blocking operations using Lwt

### 🔌 Compatibility
- **Standard API**: 100% Ethereum JSON-RPC compatible
- **Drop-in Replacement**: Works with existing code
- **Any Language**: HTTP/JSON-RPC is universal

### 📊 Transparency
- **Consensus Statistics**: See agreement ratios
- **Node Health**: Track success/failure rates
- **Full Visibility**: Know which nodes agreed

## Example: Web3 DApp Integration

### Before (Single RPC)
```javascript
// Single point of trust - vulnerable!
const web3 = new Web3('https://mainnet.infura.io/v3/YOUR_KEY');
const balance = await web3.eth.getBalance(address);
```

### After (Multi-Consensus)
```javascript
// 2/3 consensus - secure!
const web3 = new Web3('http://localhost:8545');
const balance = await web3.eth.getBalance(address);
// Same API, but now validated by 3+ nodes!
```

## Example: Go Backend Integration

### Before (Single RPC)
```go
// Single point of trust - vulnerable!
client, _ := ethclient.Dial("https://mainnet.infura.io/v3/YOUR_KEY")
balance, _ := client.BalanceAt(ctx, address, nil)
```

### After (Multi-Consensus)
```go
// 2/3 consensus - secure!
client, _ := ethclient.Dial("http://localhost:8545")
balance, _ := client.BalanceAt(ctx, address, nil)
// Same API, but now validated by 3+ nodes!
```

## Production Deployment

### Docker

```dockerfile
FROM ocaml/opam:debian-11-ocaml-4.14

# Install dependencies
RUN opam install lwt cohttp-lwt-unix yojson

# Copy source
COPY . /app
WORKDIR /app

# Build
RUN dune build server/main.exe

# Expose port
EXPOSE 8545

# Run
CMD ["./_build/default/server/main.exe"]
```

```bash
docker build -t helios-consensus-server .
docker run -p 8545:8545 helios-consensus-server
```

### Systemd Service

```ini
[Unit]
Description=Helios Multi-Consensus RPC Server
After=network.target

[Service]
Type=simple
User=helios
WorkingDirectory=/opt/helios-consensus
ExecStart=/opt/helios-consensus/_build/default/server/main.exe
Restart=always

[Install]
WantedBy=multi-user.target
```

### Kubernetes

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: helios-consensus-server
spec:
  replicas: 3
  selector:
    matchLabels:
      app: helios-consensus
  template:
    metadata:
      labels:
        app: helios-consensus
    spec:
      containers:
      - name: server
        image: helios-consensus-server:latest
        ports:
        - containerPort: 8545
---
apiVersion: v1
kind: Service
metadata:
  name: helios-consensus-service
spec:
  selector:
    app: helios-consensus
  ports:
  - port: 8545
    targetPort: 8545
  type: LoadBalancer
```

## Monitoring

### Health Check Endpoint

```bash
curl http://localhost:8545/health
```

### Metrics

Track consensus statistics:
- Total requests
- Consensus success rate
- Average agreement ratio
- Node response times
- Timeout rates

## Troubleshooting

### Connection Refused
```bash
# Check server is running
curl http://localhost:8545

# Check port is open
lsof -i :8545
```

### Consensus Failures
- Ensure at least 3 endpoints configured
- Check endpoint API keys are valid
- Verify endpoints are responsive
- Increase timeout values

### Performance Issues
- Use connection pooling in clients
- Enable HTTP keep-alive
- Consider caching for read-heavy workloads

## Next Steps

1. ✅ **Start the server**: `dune exec server/main.exe`
2. ✅ **Test with cURL**: Verify it's working
3. ✅ **Update your client**: Point to `http://localhost:8545`
4. ✅ **Deploy to production**: Use Docker/K8s
5. ✅ **Monitor consensus**: Track statistics

## Resources

- **[HTTP_RPC_GUIDE.md](HTTP_RPC_GUIDE.md)** - Complete HTTP server guide
- **[RPC_API.md](RPC_API.md)** - Full API reference
- **[COMPLETE_API_SUMMARY.md](COMPLETE_API_SUMMARY.md)** - Feature summary
- **Client Examples:**
  - `clients/javascript/` - JS/TS examples
  - `clients/go/` - Go examples
  - `clients/python/` - Python examples

---

**Your existing Ethereum client code works unchanged - just point it to the Helios multi-consensus server and get automatic 2/3 consensus validation! 🎉**

