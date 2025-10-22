# Go Client for Helios Multi-Consensus RPC Server

This directory contains Go examples for connecting to the Helios multi-consensus RPC server.

## Installation

```bash
# Initialize Go module
go mod init helios-consensus-client-example

# Install go-ethereum
go get github.com/ethereum/go-ethereum@latest

# Tidy dependencies
go mod tidy
```

## Usage

```bash
# Make sure the Helios server is running on localhost:8545
# Then run the example:
go run example.go
```

## Features

All RPC calls automatically go through **2/3 majority consensus validation**:

- ✅ Get balance, nonce, code, storage
- ✅ Call contracts (read-only)
- ✅ Estimate gas
- ✅ Send transactions
- ✅ Get blocks, transactions, receipts
- ✅ Get gas prices and chain info

## Example Output

```
=== go-ethereum ethclient Example ===

Current block: 18500000
Balance: 1000000000000000000 wei
Balance: 1 ETH
Nonce: 42
Gas price: 20000000000 wei
Chain ID: 1
Latest block hash: 0x1111111111111111111111111111111111111111111111111111111111111111
Block number: 18500000
Block timestamp: 1699999999
Transaction count: 150
Contract code length: 10000 bytes
Contract call result: 0000000000000000000000000000000000000000000000000000000000000001
Gas estimate: 21000
```

## Integration with Your Go Application

```go
import (
    "github.com/ethereum/go-ethereum/ethclient"
)

func main() {
    // Connect to Helios multi-consensus server
    client, err := ethclient.Dial("http://localhost:8545")
    if err != nil {
        log.Fatal(err)
    }
    defer client.Close()
    
    // Use like any Ethereum RPC endpoint
    // All calls automatically validated by 2/3 consensus!
    blockNumber, err := client.BlockNumber(context.Background())
    // ...
}
```

## Security Benefits

When you use this client with the Helios multi-consensus server:

1. **No Single Point of Trust**: Queries 3+ consensus nodes in parallel
2. **Byzantine Fault Tolerance**: Tolerates up to 1/3 malicious nodes
3. **Automatic Validation**: 2/3 majority required for all responses
4. **Transparent**: Same API as standard Ethereum RPC
5. **Drop-in Replacement**: Works with existing go-ethereum code

## API Compatibility

100% compatible with standard Ethereum JSON-RPC API:
- All `eth_*` methods
- All `web3_*` methods
- Standard go-ethereum client interface

