# Deployment Options

## Overview

The Helios Multi-Consensus system can be deployed in several ways, depending on your needs:

1. **Manual Helios + OCaml Server** - You manage Helios processes separately
2. **OCaml-Managed Helios** - OCaml launches and manages Helios processes
3. **Remote Helios Nodes** - Connect to existing Helios instances
4. **Cloud RPC Providers** - Use Alchemy, Infura, etc. directly

## Option 1: Manual Helios Management

You run Helios processes manually, OCaml server connects to them.

### Architecture

```
┌─────────────────────────────────────────┐
│  You manage these manually:             │
│                                          │
│  Terminal 1: helios --rpc-port 8546 ... │
│  Terminal 2: helios --rpc-port 8547 ... │
│  Terminal 3: helios --rpc-port 8548 ... │
└─────────────────────────────────────────┘
                    │
                    ▼
┌─────────────────────────────────────────┐
│  OCaml Multi-Consensus Server           │
│  - Connects to ports 8546, 8547, 8548   │
│  - Validates 2/3 consensus              │
│  - Exposes HTTP on port 8545            │
└─────────────────────────────────────────┘
```

### Setup

**1. Start Helios instances:**
```bash
# Terminal 1
helios \
  --consensus-rpc https://ethereum-beacon-api.publicnode.com \
  --execution-rpc https://eth-mainnet.g.alchemy.com/v2/KEY1 \
  --rpc-port 8546 \
  --network mainnet

# Terminal 2
helios \
  --consensus-rpc https://beacon-nd-123.p2pify.com/KEY2 \
  --execution-rpc https://eth-mainnet.g.alchemy.com/v2/KEY2 \
  --rpc-port 8547 \
  --network mainnet

# Terminal 3
helios \
  --consensus-rpc https://lodestar-mainnet.chainsafe.io \
  --execution-rpc https://mainnet.infura.io/v3/KEY3 \
  --rpc-port 8548 \
  --network mainnet
```

**2. Configure OCaml server (`server/main.ml`):**
```ocaml
let endpoints = [
  { url = "http://localhost:8546"; name = "helios-1"; timeout = 10.0 };
  { url = "http://localhost:8547"; name = "helios-2"; timeout = 10.0 };
  { url = "http://localhost:8548"; name = "helios-3"; timeout = 10.0 };
]
```

**3. Start OCaml server:**
```bash
dune exec server/main.exe
```

### Pros & Cons

**Pros:**
- ✅ Full control over each Helios instance
- ✅ Easy to debug individual instances
- ✅ Can use different Helios versions

**Cons:**
- ❌ Manual process management
- ❌ No auto-restart
- ❌ Multiple terminals/processes to manage

## Option 2: OCaml-Managed Helios (Recommended)

OCaml launches and manages all Helios processes automatically.

### Architecture

```
┌──────────────────────────────────────────────────────┐
│  OCaml Application (Single Process)                  │
│                                                       │
│  ┌────────────────────────────────────────────────┐ │
│  │  Helios Process Manager                        │ │
│  │  - Launches Helios processes                   │ │
│  │  - Monitors health                             │ │
│  │  - Auto-restarts on failure                    │ │
│  └────────┬───────────────┬───────────────┬────────┘ │
│           │               │               │          │
│           ▼               ▼               ▼          │
│   ┌───────────┐   ┌───────────┐   ┌───────────┐    │
│   │ Helios    │   │ Helios    │   │ Helios    │    │
│   │ :8546     │   │ :8547     │   │ :8548     │    │
│   └───────────┘   └───────────┘   └───────────┘    │
│                                                       │
│  ┌────────────────────────────────────────────────┐ │
│  │  Multi-Consensus Client                        │ │
│  └────────────────────────────────────────────────┘ │
│                                                       │
│  ┌────────────────────────────────────────────────┐ │
│  │  HTTP JSON-RPC Server (:8545)                  │ │
│  └────────────────────────────────────────────────┘ │
└──────────────────────────────────────────────────────┘
```

### Setup

**1. Configure in OCaml (`server/managed_server.ml`):**
```ocaml
let configs = [
  make_config
    ~consensus_rpc:"https://ethereum-beacon-api.publicnode.com"
    ~execution_rpc:"https://eth-mainnet.g.alchemy.com/v2/KEY1"
    ~rpc_port:8546
    ();
  make_config
    ~consensus_rpc:"https://beacon-nd-123.p2pify.com/KEY2"
    ~execution_rpc:"https://eth-mainnet.g.alchemy.com/v2/KEY2"
    ~rpc_port:8547
    ();
  make_config
    ~consensus_rpc:"https://lodestar-mainnet.chainsafe.io"
    ~execution_rpc:"https://mainnet.infura.io/v3/KEY3"
    ~rpc_port:8548
    ();
]
```

**2. Start (single command):**
```bash
dune exec server/managed_server.exe
```

That's it! Everything is managed automatically.

### Pros & Cons

**Pros:**
- ✅ Single command to start everything
- ✅ Auto-restart on failure
- ✅ Integrated health monitoring
- ✅ Coordinated lifecycle management
- ✅ Single binary deployment

**Cons:**
- ❌ Requires Helios binary installed
- ❌ All instances use same Helios version

## Option 3: Remote Helios Nodes

Connect to existing Helios instances running on other machines.

### Architecture

```
┌─────────────────────────────────────────┐
│  OCaml Multi-Consensus Server           │
│  (Your machine)                          │
└─────────────────────────────────────────┘
                    │
        ┌───────────┼───────────┐
        │           │           │
        ▼           ▼           ▼
┌─────────────┐ ┌─────────────┐ ┌─────────────┐
│ Helios Node │ │ Helios Node │ │ Helios Node │
│ Server 1    │ │ Server 2    │ │ Server 3    │
│ :8545       │ │ :8545       │ │ :8545       │
└─────────────┘ └─────────────┘ └─────────────┘
```

### Setup

**Configure OCaml server:**
```ocaml
let endpoints = [
  { url = "http://helios-1.example.com:8545"; name = "remote-1"; timeout = 10.0 };
  { url = "http://helios-2.example.com:8545"; name = "remote-2"; timeout = 10.0 };
  { url = "http://helios-3.example.com:8545"; name = "remote-3"; timeout = 10.0 };
]
```

### Pros & Cons

**Pros:**
- ✅ Distributed across multiple machines
- ✅ Better fault isolation
- ✅ Can use different networks/regions

**Cons:**
- ❌ Network latency
- ❌ Need to manage remote Helios instances
- ❌ More complex infrastructure

## Option 4: Cloud RPC Providers

Use cloud RPC providers directly (no Helios needed).

### Architecture

```
┌─────────────────────────────────────────┐
│  OCaml Multi-Consensus Server           │
└─────────────────────────────────────────┘
                    │
        ┌───────────┼───────────┐
        │           │           │
        ▼           ▼           ▼
┌─────────────┐ ┌─────────────┐ ┌─────────────┐
│  Alchemy    │ │  Alchemy    │ │   Infura    │
│  (Account1) │ │  (Account2) │ │  (Account3) │
└─────────────┘ └─────────────┘ └─────────────┘
```

### Setup

**Configure OCaml server:**
```ocaml
let endpoints = [
  { url = "https://eth-mainnet.g.alchemy.com/v2/KEY1"; 
    name = "alchemy-1"; timeout = 10.0 };
  { url = "https://eth-mainnet.g.alchemy.com/v2/KEY2"; 
    name = "alchemy-2"; timeout = 10.0 };
  { url = "https://mainnet.infura.io/v3/KEY3"; 
    name = "infura"; timeout = 10.0 };
]
```

### Pros & Cons

**Pros:**
- ✅ No Helios installation needed
- ✅ Managed infrastructure
- ✅ High availability
- ✅ Fast sync (no local sync needed)

**Cons:**
- ❌ Still trusting cloud providers (but with 2/3 consensus)
- ❌ API rate limits
- ❌ Costs for API usage

## Comparison Matrix

| Feature | Manual Helios | OCaml-Managed | Remote Helios | Cloud RPC |
|---------|--------------|---------------|---------------|-----------|
| **Setup Complexity** | Medium | Low | High | Low |
| **Auto-Restart** | No | Yes | No | N/A |
| **Single Command** | No | Yes | Yes | Yes |
| **Helios Required** | Yes | Yes | Yes | No |
| **Network Latency** | Low | Low | Medium | Medium |
| **Fault Isolation** | Low | Low | High | High |
| **Infrastructure** | Local | Local | Distributed | Cloud |
| **Cost** | Free | Free | Server costs | API costs |
| **Best For** | Development | Production | Enterprise | Quick start |

## Recommended Deployment

### Development
**Option 2: OCaml-Managed Helios**
- Easy to start/stop
- Auto-restart during development
- Single command

### Production (Small Scale)
**Option 2: OCaml-Managed Helios**
- Single binary deployment
- Built-in monitoring
- Auto-recovery

### Production (Large Scale)
**Option 3: Remote Helios Nodes**
- Distributed across regions
- Better fault tolerance
- Scalable

### Quick Start / Testing
**Option 4: Cloud RPC Providers**
- No infrastructure needed
- Fast to set up
- Good for testing

## Hybrid Approach

You can also mix different options:

```ocaml
let endpoints = [
  (* Local managed Helios *)
  { url = "http://localhost:8546"; name = "local-1"; timeout = 10.0 };
  
  (* Remote Helios *)
  { url = "http://helios-remote.example.com:8545"; name = "remote-1"; timeout = 10.0 };
  
  (* Cloud RPC *)
  { url = "https://eth-mainnet.g.alchemy.com/v2/KEY"; name = "alchemy"; timeout = 10.0 };
]
```

This gives you:
- ✅ Local low-latency node
- ✅ Remote backup
- ✅ Cloud fallback

## Next Steps

1. **Choose your deployment option** based on your needs
2. **Follow the setup guide** for that option
3. **Configure endpoints** in your OCaml code
4. **Start the server** and test
5. **Connect clients** to `http://localhost:8545`

## Documentation

- **[HELIOS_PROCESS_MANAGEMENT.md](HELIOS_PROCESS_MANAGEMENT.md)** - OCaml-managed Helios guide
- **[HTTP_RPC_GUIDE.md](HTTP_RPC_GUIDE.md)** - HTTP server setup
- **[MULTI_LANGUAGE_SUPPORT.md](MULTI_LANGUAGE_SUPPORT.md)** - Client integration
- **[README.md](README.md)** - Main documentation

---

**Choose the deployment option that best fits your needs - all provide 2/3 consensus validation! 🚀**

