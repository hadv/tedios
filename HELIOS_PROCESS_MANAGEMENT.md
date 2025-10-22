# Helios Process Management from OCaml

## Overview

You can **launch, manage, and monitor Helios client processes directly from OCaml code**. This provides a fully integrated solution where your OCaml server:

1. **Launches** multiple Helios client processes
2. **Monitors** their health and sync status
3. **Auto-restarts** failed instances
4. **Queries** them with 2/3 consensus validation
5. **Exposes** results via HTTP JSON-RPC

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│  Your OCaml Application                                     │
│                                                              │
│  ┌────────────────────────────────────────────────────┐    │
│  │  Helios Process Manager (OCaml)                    │    │
│  │  - Launch Helios processes                         │    │
│  │  - Monitor health                                  │    │
│  │  - Auto-restart on failure                         │    │
│  └────────────┬───────────────┬───────────────┬───────┘    │
│               │               │               │             │
│               ▼               ▼               ▼             │
│       ┌─────────────┐ ┌─────────────┐ ┌─────────────┐     │
│       │ Helios Proc │ │ Helios Proc │ │ Helios Proc │     │
│       │ Port: 8546  │ │ Port: 8547  │ │ Port: 8548  │     │
│       └─────────────┘ └─────────────┘ └─────────────┘     │
│                                                              │
│  ┌────────────────────────────────────────────────────┐    │
│  │  Multi-Consensus Client                            │    │
│  │  - Query all Helios instances in parallel          │    │
│  │  - Validate 2/3 consensus                          │    │
│  └────────────────────────────────────────────────────┘    │
│                                                              │
│  ┌────────────────────────────────────────────────────┐    │
│  │  HTTP JSON-RPC Server (Port 8545)                  │    │
│  │  - Expose to Go/JS/Python clients                  │    │
│  └────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────┘
                           │
                           ▼
              External Clients (Go/JS/Python)
```

## Features

### ✅ Process Lifecycle Management
- **Launch** Helios processes with custom configuration
- **Stop** processes gracefully
- **Restart** processes on failure
- **Monitor** process state (running/stopped)

### ✅ Health Monitoring
- **Health checks** via RPC calls
- **Sync status** monitoring
- **Auto-restart** on failure
- **Cluster statistics** (running/total)

### ✅ Configuration
- **Consensus RPC** endpoint (beacon chain)
- **Execution RPC** endpoint (Geth, Erigon, etc.)
- **RPC port** for each instance
- **Network** (mainnet, goerli, sepolia)
- **Checkpoint** for faster sync
- **Log level** (info, debug, trace)

### ✅ Cluster Management
- **Multiple instances** managed together
- **Automatic endpoint discovery**
- **Coordinated shutdown**
- **Health monitoring** for all instances

## API Reference

### Basic Process Management

```ocaml
(** Create Helios configuration *)
let config = Helios_process_manager.make_config
  ~consensus_rpc:"https://ethereum-beacon-api.publicnode.com"
  ~execution_rpc:"https://eth-mainnet.g.alchemy.com/v2/YOUR_KEY"
  ~rpc_port:8546
  ~network:"mainnet"
  ~log_level:"info"
  ()

(** Start Helios process *)
let%lwt handle = Helios_process_manager.start_helios config

(** Check if running *)
let running = Helios_process_manager.is_running handle

(** Get endpoint *)
let endpoint = Helios_process_manager.get_endpoint handle

(** Wait for ready *)
let%lwt ready = Helios_process_manager.wait_for_ready handle ~timeout:60.0 ()

(** Stop process *)
let%lwt () = Helios_process_manager.stop_helios handle
```

### Cluster Management

```ocaml
open Helios_process_manager.ClusterManager

(** Create cluster with auto-restart *)
let cluster = create ~auto_restart:true ()

(** Add Helios instance to cluster *)
let%lwt handle = add_helios cluster config

(** Get all endpoints *)
let endpoints = get_all_endpoints cluster

(** Get only running endpoints *)
let running_endpoints = get_running_endpoints cluster

(** Health check all instances *)
let%lwt health_results = health_check_all cluster

(** Get cluster statistics *)
let (running, total) = get_stats cluster

(** Monitor cluster (auto-restart failed instances) *)
let _monitor_thread = monitor_cluster cluster

(** Stop all instances *)
let%lwt () = stop_all cluster
```

### Integration with Multi-Consensus

```ocaml
(** Create cluster and start Helios instances *)
let cluster = ClusterManager.create () in

let configs = [
  make_config ~consensus_rpc:"..." ~execution_rpc:"..." ~rpc_port:8546 ();
  make_config ~consensus_rpc:"..." ~execution_rpc:"..." ~rpc_port:8547 ();
  make_config ~consensus_rpc:"..." ~execution_rpc:"..." ~rpc_port:8548 ();
] in

let%lwt _handles = Lwt_list.map_p (ClusterManager.add_helios cluster) configs in

(** Get endpoints from running instances *)
let endpoints = ClusterManager.get_running_endpoints cluster in

(** Create multi-consensus client *)
let client = Helios_consensus.create endpoints in

(** Query with 2/3 consensus *)
let%lwt (result, stats) = Helios_consensus.block_number client in

match result with
| Consensus block_num -> 
    Printf.printf "Block: %Ld (consensus: %.0f%%)\n" 
      block_num (stats.agreement_ratio *. 100.0)
| _ -> Printf.printf "No consensus\n"
```

## Configuration Examples

### Mainnet with Multiple Providers

```ocaml
let configs = [
  (* Alchemy + PublicNode *)
  make_config
    ~consensus_rpc:"https://ethereum-beacon-api.publicnode.com"
    ~execution_rpc:"https://eth-mainnet.g.alchemy.com/v2/KEY1"
    ~rpc_port:8546
    ~network:"mainnet"
    ();
  
  (* Alchemy + P2Pify *)
  make_config
    ~consensus_rpc:"https://beacon-nd-123-456-789.p2pify.com/KEY2"
    ~execution_rpc:"https://eth-mainnet.g.alchemy.com/v2/KEY2"
    ~rpc_port:8547
    ~network:"mainnet"
    ();
  
  (* Infura + ChainSafe *)
  make_config
    ~consensus_rpc:"https://lodestar-mainnet.chainsafe.io"
    ~execution_rpc:"https://mainnet.infura.io/v3/KEY3"
    ~rpc_port:8548
    ~network:"mainnet"
    ();
]
```

### With Checkpoint for Faster Sync

```ocaml
let config = make_config
  ~consensus_rpc:"https://ethereum-beacon-api.publicnode.com"
  ~execution_rpc:"https://eth-mainnet.g.alchemy.com/v2/KEY"
  ~rpc_port:8546
  ~checkpoint:(Some "0x1234...") (* Recent finalized block root *)
  ~network:"mainnet"
  ()
```

### With Custom Data Directory

```ocaml
let config = make_config
  ~consensus_rpc:"https://ethereum-beacon-api.publicnode.com"
  ~execution_rpc:"https://eth-mainnet.g.alchemy.com/v2/KEY"
  ~rpc_port:8546
  ~data_dir:(Some "/var/lib/helios/instance1")
  ~network:"mainnet"
  ()
```

### Testnet (Sepolia)

```ocaml
let config = make_config
  ~consensus_rpc:"https://sepolia-beacon-api.publicnode.com"
  ~execution_rpc:"https://eth-sepolia.g.alchemy.com/v2/KEY"
  ~rpc_port:8546
  ~network:"sepolia"
  ()
```

## Complete Example: Managed Server

```ocaml
open Lwt.Infix
open Helios_process_manager

let () =
  Lwt_main.run begin
    (* Create cluster with auto-restart *)
    let cluster = ClusterManager.create ~auto_restart:true () in
    
    (* Configure 3 Helios instances *)
    let configs = [
      make_config ~consensus_rpc:"..." ~execution_rpc:"..." ~rpc_port:8546 ();
      make_config ~consensus_rpc:"..." ~execution_rpc:"..." ~rpc_port:8547 ();
      make_config ~consensus_rpc:"..." ~execution_rpc:"..." ~rpc_port:8548 ();
    ] in
    
    (* Start all instances *)
    Printf.printf "Starting Helios cluster...\n";
    let%lwt handles = Lwt_list.map_p (ClusterManager.add_helios cluster) configs in
    
    (* Wait for all to be ready *)
    let%lwt _ready = Lwt_list.map_p (fun h ->
      wait_for_ready h ~timeout:120.0 ()
    ) handles in
    
    (* Get endpoints *)
    let endpoints = ClusterManager.get_running_endpoints cluster in
    Printf.printf "✓ %d Helios instances running\n" (List.length endpoints);
    
    (* Create multi-consensus client *)
    let client = Helios_consensus.create endpoints in
    
    (* Start cluster monitoring (auto-restart) *)
    let _monitor = ClusterManager.monitor_cluster cluster in
    
    (* Start HTTP server *)
    (* Json_rpc_server.start ~port:8545 ~client () *)
    
    (* Handle shutdown *)
    let shutdown _ =
      let%lwt () = ClusterManager.stop_all cluster in
      exit 0
    in
    Lwt_unix.on_signal Sys.sigint shutdown |> ignore;
    
    (* Keep running *)
    let rec loop () =
      let%lwt () = Lwt_unix.sleep 10.0 in
      let (running, total) = ClusterManager.get_stats cluster in
      Printf.printf "Cluster: %d/%d running\n" running total;
      loop ()
    in
    loop ()
  end
```

## Benefits

### 🎯 Fully Integrated
- **Single binary** - No need to manage separate Helios processes
- **Coordinated lifecycle** - Start/stop everything together
- **Automatic configuration** - Endpoints discovered automatically

### 🔄 Auto-Recovery
- **Health monitoring** - Continuous health checks
- **Auto-restart** - Failed instances restarted automatically
- **Graceful degradation** - Continue with available instances

### 📊 Observability
- **Process state** - Know which instances are running
- **Health status** - RPC-based health checks
- **Cluster statistics** - Overall cluster health
- **Log monitoring** - Capture Helios logs

### 🚀 Performance
- **Parallel startup** - All instances start concurrently
- **Fast recovery** - Quick restart on failure
- **Resource efficient** - Shared process management

## Deployment

### Development

```bash
# Build
dune build server/managed_server.exe

# Run
dune exec server/managed_server.exe
```

### Production

```bash
# Build release
dune build --profile=release server/managed_server.exe

# Run
./_build/default/server/managed_server.exe
```

### Systemd Service

```ini
[Unit]
Description=Helios Multi-Consensus Managed Server
After=network.target

[Service]
Type=simple
User=helios
WorkingDirectory=/opt/helios-consensus
ExecStart=/opt/helios-consensus/_build/default/server/managed_server.exe
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
```

### Docker

```dockerfile
FROM ocaml/opam:debian-11-ocaml-4.14

# Install Helios
RUN curl -L https://github.com/a16z/helios/releases/download/VERSION/helios -o /usr/local/bin/helios
RUN chmod +x /usr/local/bin/helios

# Install OCaml dependencies
RUN opam install lwt lwt.unix

# Copy and build
COPY . /app
WORKDIR /app
RUN dune build server/managed_server.exe

# Expose port
EXPOSE 8545

# Run
CMD ["./_build/default/server/managed_server.exe"]
```

## Comparison: Manual vs Managed

| Aspect | Manual Management | OCaml Managed |
|--------|------------------|---------------|
| **Startup** | Start each Helios separately | Single command |
| **Configuration** | Multiple config files | OCaml code |
| **Monitoring** | External tools needed | Built-in |
| **Auto-restart** | Requires systemd/supervisor | Built-in |
| **Coordination** | Manual | Automatic |
| **Observability** | Separate logging | Integrated |
| **Deployment** | Multiple processes | Single binary |

## Next Steps

1. ✅ **Install Helios**: Download from https://github.com/a16z/helios
2. ✅ **Configure endpoints**: Set consensus/execution RPC URLs
3. ✅ **Build server**: `dune build server/managed_server.exe`
4. ✅ **Run**: `dune exec server/managed_server.exe`
5. ✅ **Connect clients**: Point to `http://localhost:8545`

## Examples

See `examples/managed_helios.ml` for complete working examples:
- Basic process management
- Cluster management
- Integration with consensus
- Auto-restart on failure

Run examples:
```bash
dune exec examples/managed_helios.exe
```

---

**Now you can manage everything from OCaml - launch Helios processes, monitor health, auto-restart failures, and expose via HTTP with 2/3 consensus! 🚀**

