# Quick Start Guide

Get started with Helios Multi-Consensus Client in 5 minutes!

## Prerequisites

- OCaml 4.14 or later
- opam (OCaml package manager)
- Basic familiarity with Lwt (OCaml promises)

## Installation

### 1. Clone the repository

```bash
git clone https://github.com/hadv/tedios.git
cd tedios
```

### 2. Install dependencies

```bash
opam install . --deps-only
```

### 3. Build the project

```bash
make build
```

### 4. Run tests

```bash
make test
```

## Your First Multi-Consensus Client

### Step 1: Configure Endpoints

Create a file `my_client.ml`:

```ocaml
open Helios_consensus
open Lwt.Infix

(* Configure at least 3 consensus endpoints *)
let endpoints = [
  make_endpoint 
    ~url:"https://ethereum-beacon-api.publicnode.com"
    ~name:"PublicNode"
    ~timeout:15.0
    ();
  make_endpoint
    ~url:"https://your-second-node.com"
    ~name:"SecondNode"
    ~timeout:15.0
    ();
  make_endpoint
    ~url:"https://your-third-node.com"
    ~name:"ThirdNode"
    ~timeout:15.0
    ();
]
```

### Step 2: Create Client

```ocaml
let run () =
  (* Create multi-consensus client *)
  let%lwt client = create_client endpoints in
  
  (* Your code here *)
  
  (* Always close the client when done *)
  let%lwt () = Client.close client in
  Lwt.return_unit
```

### Step 3: Fetch Data with Consensus

```ocaml
let run () =
  let%lwt client = create_client endpoints in
  
  (* Get block header with consensus validation *)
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

let () = Lwt_main.run (run ())
```

### Step 4: Run Your Client

```bash
ocamlfind ocamlopt -package helios_consensus,lwt.unix -linkpkg my_client.ml -o my_client
./my_client
```

Or using dune:

```
(executable
 (name my_client)
 (libraries helios_consensus lwt lwt.unix))
```

```bash
dune exec ./my_client.exe
```

## Common Operations

### Get Account Balance

```ocaml
let%lwt (result, stats) = 
  Client.get_balance client ~address:"0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb"
in

match result with
| Consensus balance ->
    Printf.printf "Balance: %Ld wei\n" balance;
| _ ->
    Printf.printf "Failed to get consensus on balance\n";
```

### Call Smart Contract

```ocaml
let%lwt (result, stats) = 
  Client.call_contract client
    ~address:"0xContractAddress"
    ~data:"0xFunctionSignature"
in

match result with
| Consensus response ->
    Printf.printf "Contract response: %s\n" response;
| _ ->
    Printf.printf "Failed to get consensus on contract call\n";
```

### Get Execution Payload

```ocaml
let%lwt (result, stats) = 
  Client.get_execution_payload client 18000000L
in

match result with
| Consensus payload ->
    Printf.printf "Block hash: %s\n" payload.block_hash;
    Printf.printf "State root: %s\n" payload.state_root;
| _ ->
    Printf.printf "Failed to get consensus on payload\n";
```

## Understanding Consensus Results

### Consensus Achieved

```ocaml
Consensus value
```

- ✓ At least 2/3 of nodes responded successfully
- ✓ At least 2/3 of successful responses agree on the value
- Safe to use the value

### No Consensus

```ocaml
NoConsensus "reason"
```

- ✗ Nodes responded but couldn't agree
- Possible reasons:
  - Nodes returning different values
  - Not enough agreement (< 2/3)
- **Do not use any value** - data is inconsistent

### Insufficient Responses

```ocaml
InsufficientResponses n
```

- ✗ Too many nodes failed or timed out
- Only `n` nodes responded successfully (< 2/3 of total)
- **Do not use any value** - not enough data

## Monitoring Consensus Health

### Check Statistics

```ocaml
let%lwt (result, stats) = Client.get_block_header client 18000000L in

Printf.printf "Total nodes: %d\n" stats.total_nodes;
Printf.printf "Successful: %d\n" stats.successful_responses;
Printf.printf "Failed: %d\n" stats.failed_responses;
Printf.printf "Timeouts: %d\n" stats.timeout_responses;
Printf.printf "Agreement: %.1f%%\n" (stats.agreement_ratio *. 100.0);
```

### Interpreting Statistics

- **100% agreement**: All nodes agree (ideal)
- **66-99% agreement**: Consensus achieved, some disagreement
- **< 66% agreement**: No consensus (concerning)
- **High timeout rate**: Network issues or slow nodes
- **High failure rate**: Node configuration issues

## Best Practices

### 1. Use At Least 3 Nodes

```ocaml
(* ✓ Good - minimum for 2/3 consensus *)
let endpoints = [node1; node2; node3]

(* ✗ Bad - will fail *)
let endpoints = [node1; node2]
```

### 2. Choose Diverse Nodes

```ocaml
(* ✓ Good - different operators *)
let endpoints = [
  make_endpoint ~url:"https://provider-a.com" ~name:"ProviderA" ();
  make_endpoint ~url:"https://provider-b.com" ~name:"ProviderB" ();
  make_endpoint ~url:"https://provider-c.com" ~name:"ProviderC" ();
]

(* ✗ Bad - all from same provider *)
let endpoints = [
  make_endpoint ~url:"https://provider-a.com/node1" ~name:"Node1" ();
  make_endpoint ~url:"https://provider-a.com/node2" ~name:"Node2" ();
  make_endpoint ~url:"https://provider-a.com/node3" ~name:"Node3" ();
]
```

### 3. Set Appropriate Timeouts

```ocaml
(* ✓ Good - reasonable timeouts *)
make_endpoint ~url:"..." ~name:"..." ~timeout:15.0 ()

(* ✗ Too short - may cause false timeouts *)
make_endpoint ~url:"..." ~name:"..." ~timeout:1.0 ()

(* ✗ Too long - slow failure detection *)
make_endpoint ~url:"..." ~name:"..." ~timeout:120.0 ()
```

### 4. Always Close Clients

```ocaml
(* ✓ Good - cleanup resources *)
let run () =
  let%lwt client = create_client endpoints in
  (* ... use client ... *)
  Client.close client

(* ✗ Bad - resource leak *)
let run () =
  let%lwt client = create_client endpoints in
  (* ... use client ... *)
  Lwt.return_unit  (* forgot to close! *)
```

### 5. Handle All Result Cases

```ocaml
(* ✓ Good - handle all cases *)
match result with
| Consensus value -> (* use value *)
| NoConsensus reason -> (* log and handle *)
| InsufficientResponses n -> (* log and handle *)

(* ✗ Bad - ignoring errors *)
match result with
| Consensus value -> (* use value *)
| _ -> ()  (* silent failure! *)
```

## Troubleshooting

### "At least 3 endpoints required"

**Problem**: Trying to create client with < 3 endpoints

**Solution**: Add more endpoints to your configuration

### All Requests Timeout

**Problem**: Timeout value too low or network issues

**Solutions**:
- Increase timeout value
- Check network connectivity
- Verify endpoint URLs are correct

### No Consensus Achieved

**Problem**: Nodes returning different values

**Solutions**:
- Check if nodes are in sync
- Verify all nodes are on the same network (mainnet/testnet)
- Check node health and reliability

### High Failure Rate

**Problem**: Many nodes failing to respond

**Solutions**:
- Verify endpoint URLs and API keys
- Check node status/health
- Review node logs for errors

## Next Steps

- Read the [Architecture Documentation](ARCHITECTURE.md) for deeper understanding
- Check out [Advanced Examples](examples/advanced_usage.ml)
- Review the [API Documentation](lib/helios_consensus.ml)
- Run the examples: `make example`

## Getting Help

- Check the [README](README.md) for more information
- Review test cases in `test/` directory
- Open an issue on GitHub

## Example Projects

See the `examples/` directory for complete working examples:

- `basic_usage.ml` - Simple consensus operations
- `advanced_usage.ml` - Advanced patterns and monitoring

Happy coding with multi-consensus security! 🚀

