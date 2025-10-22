# Helios Multi-Consensus Client

A secure OCaml wrapper for [Helios](https://github.com/a16z/helios) light client that supports multiple consensus RPC endpoints with 2/3 majority validation.

## Overview

The original Helios light client supports only a single consensus RPC endpoint, creating a single point of trust. This library enhances security by:

- Supporting **multiple consensus RPC endpoints**
- Requiring **2/3 majority agreement** before accepting data
- Using **OCaml applicative functors** for composable concurrent operations
- Leveraging **Lwt** for efficient asynchronous I/O
- Providing comprehensive **error handling and timeout management**

## Features

- ✅ **Multi-consensus validation**: Data is only accepted when 2/3+ nodes agree
- ✅ **Parallel execution**: All RPC calls execute concurrently using Lwt
- ✅ **Complete RPC API**: All 30+ Ethereum JSON-RPC methods supported
- ✅ **HTTP JSON-RPC Server**: Expose as HTTP server for Go, JavaScript, Python clients
- ✅ **Helios Process Management**: Launch and manage Helios processes from OCaml
- ✅ **Auto-restart**: Automatic health monitoring and restart on failure
- ✅ **Applicative functor design**: Clean, composable architecture
- ✅ **Timeout handling**: Per-endpoint timeout configuration
- ✅ **Detailed statistics**: Track consensus success rates and node health
- ✅ **Type-safe**: Full OCaml type safety with no runtime surprises
- ✅ **Extensible**: Easy to add new RPC methods or client implementations

## Architecture

### Core Components

1. **Applicative Functors** (`lib/applicative.ml`)
   - Generic applicative functor interface
   - Parallel execution using Lwt
   - List traversal and sequencing operations

2. **Consensus Logic** (`lib/consensus.ml`)
   - 2/3 majority calculation
   - Response aggregation
   - Statistical analysis

3. **Client Implementations** (`lib/helios_client.ml`)
   - HTTP-based Helios RPC client
   - JSON-RPC protocol handling
   - Timeout and error management

4. **Multi-Consensus Wrapper** (`lib/multi_consensus_client.ml`)
   - Functor-based design for flexibility
   - Parallel execution across all endpoints
   - Automatic consensus validation

5. **Helios Process Manager** (`lib/helios_process_manager.ml`)
   - Launch and manage Helios client processes
   - Health monitoring and auto-restart
   - Cluster management for multiple instances

## Installation

### Prerequisites

- OCaml >= 4.14
- opam package manager

### Install Dependencies

```bash
opam install . --deps-only
```

### Build

```bash
dune build
```

### Run Tests

```bash
dune test
```

## Usage

### Option 1: OCaml Library

#### Basic Example

```ocaml
open Helios_consensus
open Lwt.Infix

let () =
  Lwt_main.run begin
    (* Configure multiple consensus endpoints *)
    let endpoints = [
      make_endpoint 
        ~url:"https://ethereum-beacon-api.publicnode.com"
        ~name:"PublicNode"
        ~timeout:15.0
        ();
      make_endpoint
        ~url:"https://beacon.example1.com"
        ~name:"Provider1"
        ~timeout:15.0
        ();
      make_endpoint
        ~url:"https://beacon.example2.com"
        ~name:"Provider2"
        ~timeout:15.0
        ();
    ] in
    
    (* Create multi-consensus client *)
    let%lwt client = create_client endpoints in
    
    (* Fetch block header with consensus validation *)
    let%lwt (result, stats) = Client.get_block_header client 18000000L in
    
    match result with
    | Consensus header ->
        Printf.printf "✓ Consensus achieved!\n";
        Printf.printf "  Block: %Ld\n" header.number;
        Printf.printf "  Hash: %s\n" header.hash;
        Printf.printf "  Agreement: %.1f%%\n" (stats.agreement_ratio *. 100.0);
    | NoConsensus reason ->
        Printf.printf "✗ No consensus: %s\n" reason;
    | InsufficientResponses n ->
        Printf.printf "✗ Only %d nodes responded\n" n;
    
    Client.close client
  end
```

### Option 2: HTTP JSON-RPC Server (for Go, JS, Python clients)

Start the server to expose all RPC methods via HTTP:

```bash
# Configure endpoints in server/main.ml
dune exec server/main.exe
# Server runs on http://localhost:8545
```

Then use from **any language**:

**JavaScript (Web3.js):**
```javascript
const web3 = new Web3('http://localhost:8545');
const balance = await web3.eth.getBalance('0x742d35Cc...');
// Automatically validated by 2/3 consensus!
```

**Go (go-ethereum):**
```go
client, _ := ethclient.Dial("http://localhost:8545")
balance, _ := client.BalanceAt(ctx, address, nil)
// Automatically validated by 2/3 consensus!
```

**Python (web3.py):**
```python
w3 = Web3(Web3.HTTPProvider('http://localhost:8545'))
balance = w3.eth.get_balance('0x742d35Cc...')
# Automatically validated by 2/3 consensus!
```

**See [HTTP_RPC_GUIDE.md](HTTP_RPC_GUIDE.md) for complete documentation.**

Client examples available in:
- `clients/javascript/` - Web3.js, ethers.js, raw fetch
- `clients/go/` - go-ethereum examples
- `clients/python/` - web3.py examples

#### Advanced Usage

```ocaml
(* Get balance with consensus *)
let%lwt (balance_result, stats) =
  Client.get_balance client ~address:"0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb" 
in

(* Call smart contract with consensus *)
let%lwt (call_result, stats) = 
  Client.call_contract client 
    ~address:"0xContractAddress"
    ~data:"0xFunctionSignature"
in

(* Check consensus statistics *)
Printf.printf "Successful responses: %d/%d\n" 
  stats.successful_responses 
  stats.total_nodes;
Printf.printf "Failed: %d, Timeouts: %d\n"
  stats.failed_responses
  stats.timeout_responses;
```

## API Reference

### Types

```ocaml
type endpoint = {
  url: string;
  name: string;
  timeout: float;
}

type 'a consensus_result =
  | Consensus of 'a              (* 2/3+ nodes agree *)
  | NoConsensus of string        (* Failed to reach consensus *)
  | InsufficientResponses of int (* Not enough successful responses *)

type consensus_stats = {
  total_nodes: int;
  successful_responses: int;
  failed_responses: int;
  timeout_responses: int;
  consensus_achieved: bool;
  agreement_ratio: float;
}
```

### Client Interface

```ocaml
module Client : sig
  type t
  
  val create : endpoint list -> t Lwt.t
  val get_block_header : t -> int64 -> (block_header consensus_result * consensus_stats) Lwt.t
  val get_execution_payload : t -> int64 -> (execution_payload consensus_result * consensus_stats) Lwt.t
  val call_contract : t -> address:string -> data:string -> (string consensus_result * consensus_stats) Lwt.t
  val get_balance : t -> address:string -> (int64 consensus_result * consensus_stats) Lwt.t
  val close : t -> unit Lwt.t
end
```

## How It Works

### 2/3 Consensus Algorithm

1. **Parallel Execution**: All RPC requests are sent concurrently to all configured endpoints
2. **Response Collection**: Responses are categorized as Success, Failure, or Timeout
3. **Validation**: 
   - At least 2/3 of total nodes must respond successfully
   - Among successful responses, at least 2/3 must agree on the same value
4. **Result**: Return consensus value or appropriate error

### Example Scenarios

**Scenario 1: 3 nodes, all agree**
- Responses: [Success(A), Success(A), Success(A)]
- Result: ✓ Consensus(A) - 100% agreement

**Scenario 2: 3 nodes, 2 agree**
- Responses: [Success(A), Success(A), Success(B)]
- Result: ✓ Consensus(A) - 66.7% agreement (meets 2/3 threshold)

**Scenario 3: 3 nodes, all disagree**
- Responses: [Success(A), Success(B), Success(C)]
- Result: ✗ NoConsensus - No majority

**Scenario 4: 3 nodes, too many failures**
- Responses: [Success(A), Failure, Timeout]
- Result: ✗ InsufficientResponses(1) - Only 1/3 responded

## Design Patterns

### Applicative Functors

The library uses applicative functors to compose parallel operations:

```ocaml
module ParallelApplicative : APPLICATIVE with type 'a t = 'a Lwt.t
```

This allows for:
- Clean separation of concerns
- Composable concurrent operations
- Type-safe parallel execution

### Functor-Based Architecture

The multi-consensus client is implemented as a functor:

```ocaml
module Make (Client : CLIENT) : MULTI_CLIENT
```

This enables:
- Easy testing with mock clients
- Support for different transport protocols
- Extensibility for custom client implementations

## Testing

Run the test suite:

```bash
dune test
```

Tests cover:
- Unanimous consensus (all nodes agree)
- 2/3 majority consensus
- No consensus scenarios
- Insufficient response handling
- Edge cases (exact 2/3 threshold)

## Examples

Run the basic usage example:

```bash
dune exec examples/basic_usage.exe
```

## Contributing

Contributions are welcome! Please ensure:
- All tests pass
- Code follows OCaml best practices
- New features include tests
- Documentation is updated

## License

MIT License - see LICENSE file for details

## References

- [Helios Light Client](https://github.com/a16z/helios)
- [Lwt Documentation](https://ocsigen.org/lwt/)
- [Applicative Functors](https://wiki.haskell.org/Applicative_functor)

