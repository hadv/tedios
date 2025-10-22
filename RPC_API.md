# Helios Multi-Consensus Client - Complete RPC API Reference

This document describes all RPC methods supported by the Helios multi-consensus client. All methods are available through the `CLIENT` module signature and are executed with 2/3 majority consensus across multiple nodes.

## Overview

The client provides **all RPC methods** supported by the original Helios light client (see [Helios RPC Documentation](https://github.com/a16z/helios/blob/master/rpc.md)), with the added security of multi-consensus validation.

## Type Definitions

### Block Tag
```ocaml
type block_tag = 
  | Latest      (* Latest block *)
  | Finalized   (* Latest finalized block *)
  | Safe        (* Latest safe block *)
  | Earliest    (* Genesis block *)
  | Number of int64  (* Specific block number *)
```

### Call Options
```ocaml
type call_opts = {
  from: string option;        (* Sender address *)
  to_addr: string;            (* Recipient address *)
  gas: int64 option;          (* Gas limit *)
  gas_price: int64 option;    (* Gas price in wei *)
  value: int64 option;        (* Value in wei *)
  data: string option;        (* Call data *)
}
```

### Log Filter
```ocaml
type log_filter = {
  from_block: block_tag option;           (* Start block *)
  to_block: block_tag option;             (* End block *)
  address: string list option;            (* Contract addresses *)
  topics: string list option list option; (* Event topics *)
}
```

## RPC Methods

### Account Methods

#### `get_balance`
Returns the balance of an account at a given block.

**Signature:**
```ocaml
val get_balance : t -> address:string -> block:block_tag -> int64 Lwt.t
```

**Example:**
```ocaml
let%lwt balance = Client.get_balance client 
  ~address:"0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb"
  ~block:Latest
in
Printf.printf "Balance: %Ld wei\n" balance
```

**Corresponds to:** `eth_getBalance`

---

#### `get_nonce`
Returns the transaction count (nonce) for an address.

**Signature:**
```ocaml
val get_nonce : t -> address:string -> block:block_tag -> int64 Lwt.t
```

**Corresponds to:** `eth_getTransactionCount`

---

#### `get_code`
Returns the bytecode at a given address.

**Signature:**
```ocaml
val get_code : t -> address:string -> block:block_tag -> string Lwt.t
```

**Corresponds to:** `eth_getCode`

---

#### `get_storage_at`
Returns the value from a storage position at a given address.

**Signature:**
```ocaml
val get_storage_at : t -> address:string -> slot:string -> block:block_tag -> string Lwt.t
```

**Corresponds to:** `eth_getStorageAt`

---

### Transaction Methods

#### `call`
Executes a message call without creating a transaction.

**Signature:**
```ocaml
val call : t -> opts:call_opts -> block:block_tag -> string Lwt.t
```

**Example:**
```ocaml
let opts = {
  from = None;
  to_addr = "0x...";
  gas = Some 100000L;
  gas_price = None;
  value = None;
  data = Some "0x70a08231...";
} in
let%lwt result = Client.call client ~opts ~block:Latest
```

**Corresponds to:** `eth_call`

---

#### `estimate_gas`
Estimates the gas needed for a transaction.

**Signature:**
```ocaml
val estimate_gas : t -> opts:call_opts -> int64 Lwt.t
```

**Corresponds to:** `eth_estimateGas`

---

#### `send_raw_transaction`
Submits a signed transaction to the network.

**Signature:**
```ocaml
val send_raw_transaction : t -> bytes:string -> string Lwt.t
```

**Returns:** Transaction hash

**Corresponds to:** `eth_sendRawTransaction`

---

#### `get_transaction_receipt`
Returns the receipt of a transaction by hash.

**Signature:**
```ocaml
val get_transaction_receipt : t -> hash:string -> string Lwt.t
```

**Corresponds to:** `eth_getTransactionReceipt`

---

#### `get_transaction_by_hash`
Returns transaction information by hash.

**Signature:**
```ocaml
val get_transaction_by_hash : t -> hash:string -> string Lwt.t
```

**Corresponds to:** `eth_getTransactionByHash`

---

#### `get_transaction_by_block_hash_and_index`
Returns transaction by block hash and index.

**Signature:**
```ocaml
val get_transaction_by_block_hash_and_index : t -> hash:string -> index:int64 -> string Lwt.t
```

**Corresponds to:** `eth_getTransactionByBlockHashAndIndex`

---

#### `get_transaction_by_block_number_and_index`
Returns transaction by block number and index.

**Signature:**
```ocaml
val get_transaction_by_block_number_and_index : t -> block:block_tag -> index:int64 -> string Lwt.t
```

**Corresponds to:** `eth_getTransactionByBlockNumberAndIndex`

---

### Block Methods

#### `get_block_by_number`
Returns block information by number.

**Signature:**
```ocaml
val get_block_by_number : t -> block:block_tag -> full_tx:bool -> block_header Lwt.t
```

**Parameters:**
- `block`: Block tag specifying which block
- `full_tx`: If true, returns full transaction objects; if false, only hashes

**Corresponds to:** `eth_getBlockByNumber`

---

#### `get_block_by_hash`
Returns block information by hash.

**Signature:**
```ocaml
val get_block_by_hash : t -> hash:string -> full_tx:bool -> block_header Lwt.t
```

**Corresponds to:** `eth_getBlockByHash`

---

#### `get_block_receipts`
Returns all transaction receipts for a block.

**Signature:**
```ocaml
val get_block_receipts : t -> block:block_tag -> string list Lwt.t
```

**Corresponds to:** `eth_getBlockReceipts`

---

#### `get_block_transaction_count_by_hash`
Returns the number of transactions in a block by hash.

**Signature:**
```ocaml
val get_block_transaction_count_by_hash : t -> hash:string -> int64 Lwt.t
```

**Corresponds to:** `eth_getBlockTransactionCountByHash`

---

#### `get_block_transaction_count_by_number`
Returns the number of transactions in a block by number.

**Signature:**
```ocaml
val get_block_transaction_count_by_number : t -> block:block_tag -> int64 Lwt.t
```

**Corresponds to:** `eth_getBlockTransactionCountByNumber`

---

#### `block_number`
Returns the current block number.

**Signature:**
```ocaml
val block_number : t -> int64 Lwt.t
```

**Corresponds to:** `eth_blockNumber`

---

### Gas and Fee Methods

#### `gas_price`
Returns the current gas price in wei.

**Signature:**
```ocaml
val gas_price : t -> int64 Lwt.t
```

**Corresponds to:** `eth_gasPrice`

---

#### `max_priority_fee_per_gas`
Returns the current max priority fee per gas.

**Signature:**
```ocaml
val max_priority_fee_per_gas : t -> int64 Lwt.t
```

**Corresponds to:** `eth_maxPriorityFeePerGas`

---

#### `blob_base_fee`
Returns the base fee per blob gas.

**Signature:**
```ocaml
val blob_base_fee : t -> block:block_tag -> int64 Lwt.t
```

**Corresponds to:** `eth_blobBaseFee`

---

### Chain Info Methods

#### `chain_id`
Returns the chain ID.

**Signature:**
```ocaml
val chain_id : t -> int64 Lwt.t
```

**Corresponds to:** `eth_chainId`

---

#### `syncing`
Returns sync status.

**Signature:**
```ocaml
val syncing : t -> bool Lwt.t
```

**Returns:** `true` if syncing, `false` if not

**Corresponds to:** `eth_syncing`

---

#### `get_coinbase`
Returns the coinbase address.

**Signature:**
```ocaml
val get_coinbase : t -> string Lwt.t
```

**Corresponds to:** `eth_coinbase`

---

#### `client_version`
Returns the client version string.

**Signature:**
```ocaml
val client_version : t -> string Lwt.t
```

**Corresponds to:** `web3_clientVersion`

---

### Log and Filter Methods

#### `get_logs`
Returns logs matching a filter.

**Signature:**
```ocaml
val get_logs : t -> filter:log_filter -> string list Lwt.t
```

**Corresponds to:** `eth_getLogs`

---

#### `new_filter`
Creates a new log filter.

**Signature:**
```ocaml
val new_filter : t -> filter:log_filter -> string Lwt.t
```

**Returns:** Filter ID

**Corresponds to:** `eth_newFilter`

---

#### `new_block_filter`
Creates a filter for new blocks.

**Signature:**
```ocaml
val new_block_filter : t -> string Lwt.t
```

**Returns:** Filter ID

**Corresponds to:** `eth_newBlockFilter`

---

#### `new_pending_transaction_filter`
Creates a filter for pending transactions.

**Signature:**
```ocaml
val new_pending_transaction_filter : t -> string Lwt.t
```

**Returns:** Filter ID

**Corresponds to:** `eth_newPendingTransactionFilter`

---

#### `get_filter_changes`
Returns changes since last poll for a filter.

**Signature:**
```ocaml
val get_filter_changes : t -> filter_id:string -> string list Lwt.t
```

**Corresponds to:** `eth_getFilterChanges`

---

#### `get_filter_logs`
Returns all logs for a filter.

**Signature:**
```ocaml
val get_filter_logs : t -> filter_id:string -> string list Lwt.t
```

**Corresponds to:** `eth_getFilterLogs`

---

### Proof Methods

#### `get_proof`
Returns the Merkle proof for an account and storage slots.

**Signature:**
```ocaml
val get_proof : t -> address:string -> slots:string list -> block:block_tag -> string Lwt.t
```

**Corresponds to:** `eth_getProof`

---

## Multi-Consensus Behavior

All RPC methods are executed with **2/3 majority consensus**:

1. **Parallel Execution**: The method is called on all configured consensus nodes simultaneously
2. **Response Collection**: Responses are collected as Success/Failure/Timeout
3. **Consensus Validation**: 
   - At least 2/3 of nodes must respond successfully
   - At least 2/3 of successful responses must agree on the value
4. **Result**: Returns consensus value or error with statistics

## Usage Example

```ocaml
open Helios_consensus

(* Create endpoints *)
let endpoints = [
  { url = "https://eth-mainnet.g.alchemy.com/v2/KEY1"; name = "alchemy1"; timeout = 10.0 };
  { url = "https://eth-mainnet.g.alchemy.com/v2/KEY2"; name = "alchemy2"; timeout = 10.0 };
  { url = "https://mainnet.infura.io/v3/KEY3"; name = "infura"; timeout = 10.0 };
]

(* Create multi-consensus client *)
let client = Client.create endpoints

(* Use any RPC method with consensus *)
let%lwt (result, stats) = Client.get_balance client 
  ~address:"0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb"
  ~block:Latest
in

match result with
| Consensus balance ->
    Printf.printf "Balance: %Ld (consensus: %.0f%%)\n" 
      balance (stats.agreement_ratio *. 100.0)
| NoConsensus msg ->
    Printf.eprintf "No consensus: %s\n" msg
| InsufficientResponses n ->
    Printf.eprintf "Only %d nodes responded\n" n
```

## Security Considerations

1. **Minimum 3 Nodes**: At least 3 consensus endpoints required
2. **Byzantine Fault Tolerance**: Tolerates up to 1/3 malicious/faulty nodes
3. **Timeout Protection**: Each node has independent timeout
4. **Transparent Statistics**: Full visibility into consensus process

## Implementation Status

- ✅ **All 30+ RPC methods** from Helios are supported
- ✅ **Type-safe** OCaml interface
- ✅ **Parallel execution** using Lwt
- ✅ **2/3 majority consensus** on all methods
- ⚠️ **Mock implementation** (requires cohttp-lwt-unix for production)

## Next Steps

To use with real HTTP endpoints:
1. Install dependencies: `opam install cohttp-lwt-unix yojson`
2. Implement `HttpClient` module with actual JSON-RPC calls
3. Replace `module HttpClient = MockClient` with real implementation

See `lib/helios_client.ml` for the complete interface definition.

