# Examples

This directory contains working examples demonstrating how to use the Helios Multi-Consensus library.

## Quick Start

Build all examples:
```bash
dune build examples/
```

Run an example:
```bash
dune exec examples/simple_example.exe
```

## Available Examples

### 1. Simple Example (`simple_example.ml`)

**What it demonstrates:**
- Creating endpoints
- Creating a multi-consensus client
- Querying block number with 2/3 consensus
- Querying account balance with consensus
- Proper client cleanup

**Run it:**
```bash
dune exec examples/simple_example.exe
```

**Expected output:**
```
╔════════════════════════════════════════════════════╗
║  Simple Multi-Consensus Example                   ║
╚════════════════════════════════════════════════════╝

Step 1: Creating endpoints...
✓ Created 3 endpoints

Step 2: Creating multi-consensus client...
✓ Client created

Step 3: Querying block number with 2/3 consensus...
✓ Block number: 18000000
  Consensus achieved: 100% agreement
  Successful responses: 3/3

Step 4: Querying balance with 2/3 consensus...
✓ Balance: 1000000000000000000 wei
  Consensus: 100%

Step 5: Closing client...
✓ Client closed

Example completed successfully!
```

**Key concepts:**
- `Helios_consensus.make_endpoint` - Create endpoint configuration
- `Helios_consensus.create` - Create multi-consensus client
- `Helios_consensus.block_number` - Query with consensus
- `Helios_consensus.get_balance` - Query balance with consensus
- Pattern matching on `consensus_result` type

### 2. Process Manager Example (`process_manager_example.ml`)

**What it demonstrates:**
- Creating a cluster manager
- Configuring multiple Helios instances
- Launching Helios processes from OCaml
- Auto-restart functionality
- Health monitoring
- Coordinated shutdown

**Run it:**
```bash
dune exec examples/process_manager_example.exe
```

**Note:** This example shows the API but doesn't actually launch Helios processes (requires Helios installed). Uncomment the code to run with real Helios.

**Key concepts:**
- `Helios_process_manager.ClusterManager.create` - Create cluster manager
- `Helios_process_manager.make_config` - Configure Helios instance
- `ClusterManager.add_helios` - Start Helios process
- `ClusterManager.get_running_endpoints` - Get endpoints from running processes
- `ClusterManager.get_stats` - Check cluster health
- `ClusterManager.stop_all` - Graceful shutdown

### 3. Consensus Scenarios (`consensus_scenarios.ml`)

**What it demonstrates:**
- Different consensus scenarios
- 100% agreement (all nodes agree)
- 67% agreement (2/3 nodes agree)
- No consensus (all nodes disagree)
- Insufficient responses (too few nodes)
- Custom mock client implementation

**Run it:**
```bash
dune exec examples/consensus_scenarios.exe
```

**Key concepts:**
- Implementing custom `CLIENT` module
- Using `Multi_consensus_client.Make` functor
- Understanding consensus thresholds
- Handling different result types
- Byzantine fault tolerance

## Code Patterns

### Creating a Client

```ocaml
(* Define endpoints *)
let endpoints = [
  Helios_consensus.make_endpoint 
    ~url:"http://localhost:8546" 
    ~name:"helios-1" ();
  Helios_consensus.make_endpoint 
    ~url:"http://localhost:8547" 
    ~name:"helios-2" ();
  Helios_consensus.make_endpoint 
    ~url:"http://localhost:8548" 
    ~name:"helios-3" ();
] in

(* Create client *)
let%lwt client = Helios_consensus.create endpoints in
```

### Querying with Consensus

```ocaml
(* Query block number *)
let%lwt (result, stats) = Helios_consensus.block_number client in

(* Handle result *)
match result with
| Helios_consensus.Consensus value ->
    Printf.printf "✓ Value: %Ld (%.0f%% consensus)\n" 
      value (stats.agreement_ratio *. 100.0)
| Helios_consensus.NoConsensus msg ->
    Printf.printf "✗ No consensus: %s\n" msg
| Helios_consensus.InsufficientResponses n ->
    Printf.printf "✗ Only %d responses\n" n
```

### Managing Helios Processes

```ocaml
(* Create cluster manager *)
let cluster = Helios_consensus.Helios_process_manager.ClusterManager.create 
  ~auto_restart:true () in

(* Configure Helios *)
let config = Helios_consensus.Helios_process_manager.make_config
  ~consensus_rpc:"https://ethereum-beacon-api.publicnode.com"
  ~execution_rpc:"https://eth-mainnet.g.alchemy.com/v2/YOUR_KEY"
  ~rpc_port:8546
  ~network:"mainnet"
  () in

(* Start Helios *)
let%lwt handle = Helios_consensus.Helios_process_manager.ClusterManager.add_helios 
  cluster config in

(* Get endpoints *)
let endpoints = Helios_consensus.Helios_process_manager.ClusterManager.get_running_endpoints 
  cluster in

(* Create client from managed processes *)
let%lwt client = Helios_consensus.create endpoints in
```

### Custom Client Implementation

```ocaml
module MyClient : Helios_consensus.Helios_client.CLIENT = struct
  type t = { (* your state *) }
  
  let create endpoint = (* create client *)
  let close t = (* cleanup *)
  
  let block_number t = (* implement RPC call *)
  let get_balance t ~address ~block = (* implement RPC call *)
  
  (* ... implement all required methods ... *)
end

(* Use with multi-consensus *)
module MyMultiClient = Helios_consensus.Multi_consensus_client.Make(MyClient)
```

## Understanding Consensus Results

The library returns a tuple `(consensus_result, consensus_stats)`:

### `consensus_result`

```ocaml
type 'a consensus_result =
  | Consensus of 'a              (* 2/3+ nodes agreed on this value *)
  | NoConsensus of string        (* Nodes disagreed, no majority *)
  | InsufficientResponses of int (* Too few nodes responded *)
```

### `consensus_stats`

```ocaml
type consensus_stats = {
  total_nodes: int;              (* Total number of nodes queried *)
  successful_responses: int;     (* Nodes that responded successfully *)
  failed_responses: int;         (* Nodes that returned errors *)
  timeout_responses: int;        (* Nodes that timed out *)
  consensus_achieved: bool;      (* Whether 2/3 consensus was reached *)
  agreement_ratio: float;        (* Ratio of agreeing nodes (0.0-1.0) *)
}
```

## Consensus Rules

1. **Minimum Responses:** At least ⌈2n/3⌉ nodes must respond successfully
2. **Agreement Threshold:** At least ⌈2n/3⌉ nodes must agree on the same value
3. **Byzantine Fault Tolerance:** Can tolerate up to ⌊n/3⌋ faulty nodes

**Examples with 3 nodes:**
- Need 2+ successful responses
- Need 2+ nodes to agree on same value
- Can tolerate 1 faulty node

**Examples with 5 nodes:**
- Need 4+ successful responses
- Need 4+ nodes to agree on same value
- Can tolerate 1 faulty node

## Next Steps

1. **Try the examples** - Run each example to see how it works
2. **Modify the code** - Change endpoints, add more queries
3. **Read the docs** - Check `../HELIOS_PROCESS_MANAGEMENT.md` for process management
4. **Build your app** - Use these patterns in your own application

## Troubleshooting

**"Unbound module Helios_consensus"**
- Make sure you've built the library: `dune build lib`

**"Connection refused"**
- The examples use mock clients by default
- For real usage, start Helios instances on the configured ports

**"Helios not found"**
- Install Helios from https://github.com/a16z/helios
- Or use remote endpoints instead of local processes

## Additional Resources

- **Main README:** `../README.md`
- **Process Management Guide:** `../HELIOS_PROCESS_MANAGEMENT.md`
- **HTTP Server Guide:** `../HTTP_RPC_GUIDE.md`
- **Deployment Options:** `../DEPLOYMENT_OPTIONS.md`
- **API Reference:** `../RPC_API.md`

