# HTTP JSON-RPC Server

This directory contains the HTTP JSON-RPC server that exposes the Helios multi-consensus client over HTTP, making it accessible from any programming language (JavaScript, Go, Python, etc.).

## Current Status

✅ **Server skeleton implemented** - The server demonstrates the multi-consensus client working correctly.

⚠️ **HTTP server pending** - Full HTTP JSON-RPC 2.0 server implementation requires additional dependencies.

## Quick Start

### Build and Run

```bash
# Build the server
dune build server/main.exe

# Run the server
dune exec server/main.exe
```

### Expected Output

```
╔════════════════════════════════════════════════════╗
║  Helios Multi-Consensus JSON-RPC Server           ║
╚════════════════════════════════════════════════════╝

Configuring consensus endpoints...
✓ Configured 3 consensus endpoints

Creating multi-consensus client...
✓ Multi-consensus client created

Starting HTTP JSON-RPC server on port 8545...
Clients can connect to: http://localhost:8545

Press Ctrl+C to stop the server
════════════════════════════════════════════════════

Testing consensus client...
✓ Block number: 1000000
  Consensus: 100% (3/3 nodes)

Server ready! (HTTP server implementation pending)
Note: Full HTTP server requires additional dependencies (cohttp-lwt-unix)
```

## Architecture

```
┌─────────────────────────────────────────────────────┐
│  Client Applications (Go/JS/Python/etc.)            │
│  HTTP JSON-RPC 2.0 requests                         │
└──────────────────────┬──────────────────────────────┘
                       │
                       ▼
        ┌──────────────────────────────┐
        │ HTTP JSON-RPC Server         │
        │ Port: 8545                   │
        │ (server/main.ml)             │
        └──────────────┬───────────────┘
                       │
                       ▼
        ┌──────────────────────────────┐
        │ Multi-Consensus Client       │
        │ (Helios_consensus library)   │
        └──────────────┬───────────────┘
                       │
         ┌─────────────┼─────────────┐
         │             │             │
         ▼             ▼             ▼
    ┌────────┐   ┌────────┐   ┌────────┐
    │Helios 1│   │Helios 2│   │Helios 3│
    │:8546   │   │:8547   │   │:8548   │
    └────────┘   └────────┘   └────────┘
```

## Configuration

The server is configured to query 3 Helios nodes:

```ocaml
let endpoints = [
  Helios_consensus.make_endpoint 
    ~url:"http://localhost:8546" 
    ~name:"helios-node-1" 
    ~timeout:10.0 ();
  
  Helios_consensus.make_endpoint 
    ~url:"http://localhost:8547" 
    ~name:"helios-node-2" 
    ~timeout:10.0 ();
  
  Helios_consensus.make_endpoint 
    ~url:"http://localhost:8548" 
    ~name:"helios-node-3" 
    ~timeout:10.0 ();
]
```

You can modify these endpoints to point to:
- Local Helios instances on different ports
- Remote Helios instances on different machines
- Cloud RPC providers (Alchemy, Infura, etc.)

## Implementing the Full HTTP Server

To implement a complete HTTP JSON-RPC 2.0 server, you'll need to:

### 1. Add HTTP Dependencies

Add to `dune` file:
```lisp
(executable
 (name main)
 (modules main)
 (libraries lwt lwt.unix helios_consensus cohttp-lwt-unix yojson)
 (preprocess (pps lwt_ppx)))
```

Install dependencies:
```bash
opam install cohttp-lwt-unix yojson
```

### 2. Implement JSON-RPC Handler

```ocaml
open Cohttp
open Cohttp_lwt_unix
open Yojson.Basic

let handle_rpc_request client body =
  let json = Yojson.Basic.from_string body in
  let method_name = json |> member "method" |> to_string in
  let params = json |> member "params" in
  let id = json |> member "id" in
  
  match method_name with
  | "eth_blockNumber" ->
      let%lwt (result, _stats) = Helios_consensus.block_number client in
      (match result with
      | Helios_consensus.Consensus block_num ->
          let response = `Assoc [
            ("jsonrpc", `String "2.0");
            ("id", id);
            ("result", `String (Printf.sprintf "0x%Lx" block_num));
          ] in
          Lwt.return (Yojson.Basic.to_string response)
      | _ ->
          let error = `Assoc [
            ("jsonrpc", `String "2.0");
            ("id", id);
            ("error", `Assoc [
              ("code", `Int (-32603));
              ("message", `String "No consensus");
            ]);
          ] in
          Lwt.return (Yojson.Basic.to_string error))
  
  | "eth_getBalance" ->
      let address = params |> index 0 |> to_string in
      let block_tag = params |> index 1 |> to_string in
      (* Parse block_tag and call get_balance *)
      (* ... *)
  
  | _ ->
      let error = `Assoc [
        ("jsonrpc", `String "2.0");
        ("id", id);
        ("error", `Assoc [
          ("code", `Int (-32601));
          ("message", `String "Method not found");
        ]);
      ] in
      Lwt.return (Yojson.Basic.to_string error)

let callback client _conn req body =
  let%lwt body_string = Cohttp_lwt.Body.to_string body in
  let%lwt response_string = handle_rpc_request client body_string in
  let response_body = Cohttp_lwt.Body.of_string response_string in
  Server.respond ~status:`OK ~body:response_body ()

let start_server ~port client =
  let server = Server.create ~mode:(`TCP (`Port port)) (callback client) in
  Printf.printf "Server listening on port %d\n" port;
  server
```

### 3. Supported RPC Methods

The server should support all standard Ethereum JSON-RPC methods:

**Account Methods:**
- `eth_getBalance`
- `eth_getTransactionCount`
- `eth_getCode`
- `eth_getStorageAt`

**Transaction Methods:**
- `eth_call`
- `eth_estimateGas`
- `eth_sendRawTransaction`
- `eth_getTransactionReceipt`
- `eth_getTransactionByHash`

**Block Methods:**
- `eth_blockNumber`
- `eth_getBlockByNumber`
- `eth_getBlockByHash`
- `eth_getBlockTransactionCountByNumber`
- `eth_getBlockTransactionCountByHash`

**Gas/Fee Methods:**
- `eth_gasPrice`
- `eth_maxPriorityFeePerGas`
- `eth_blobBaseFee`

**Chain Info:**
- `eth_chainId`
- `eth_syncing`

**Logs/Filters:**
- `eth_getLogs`
- `eth_newFilter`
- `eth_getFilterChanges`

**Proofs:**
- `eth_getProof`

## Example Client Usage

Once the HTTP server is fully implemented, clients can connect like this:

### JavaScript (Web3.js)

```javascript
const Web3 = require('web3');
const web3 = new Web3('http://localhost:8545');

// All requests automatically validated by 2/3 consensus!
const blockNumber = await web3.eth.getBlockNumber();
const balance = await web3.eth.getBalance('0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb');
```

### Go (go-ethereum)

```go
client, err := ethclient.Dial("http://localhost:8545")
blockNumber, err := client.BlockNumber(context.Background())
balance, err := client.BalanceAt(context.Background(), address, nil)
```

### Python (web3.py)

```python
from web3 import Web3
w3 = Web3(Web3.HTTPProvider('http://localhost:8545'))

block_number = w3.eth.block_number
balance = w3.eth.get_balance('0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb')
```

### cURL

```bash
curl -X POST http://localhost:8545 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}'
```

## Benefits

1. **Universal Access** - Any language can use HTTP/JSON-RPC
2. **Drop-in Replacement** - Works with existing Ethereum client libraries
3. **Transparent Security** - Same API, enhanced with 2/3 consensus validation
4. **Byzantine Fault Tolerance** - Protects against malicious or faulty nodes
5. **No Code Changes** - Existing apps work unchanged

## Next Steps

1. **Implement HTTP server** - Add cohttp-lwt-unix and JSON handling
2. **Add all RPC methods** - Implement handlers for all 30+ methods
3. **Add error handling** - Proper JSON-RPC error responses
4. **Add logging** - Request/response logging for debugging
5. **Add metrics** - Consensus statistics, response times, etc.
6. **Add authentication** - Optional API key authentication
7. **Add rate limiting** - Protect against abuse

## See Also

- **Examples:** `../examples/` - Working examples of the consensus client
- **Library:** `../lib/` - Core multi-consensus implementation
- **Documentation:** `../README.md` - Project overview

