# HTTP Client Implementation

## Overview

The Helios multi-consensus library now includes **two client implementations**:

1. **MockClient** - For testing and development (default)
2. **RealHttpClient** - For production use with actual HTTP JSON-RPC calls

## Current Status

### ✅ What's Implemented

- **Complete CLIENT interface** - All 33 RPC methods defined
- **MockClient** - Fully functional mock implementation for testing
- **RealHttpClient skeleton** - Structure ready for HTTP implementation
- **JSON-RPC request formatting** - Request builder functions
- **Response parsing** - Basic JSON response parsing

### ⚠️ What's Pending

The `RealHttpClient` currently simulates HTTP calls with mock data. To enable **real HTTP requests**, you need to:

1. Install HTTP client library: `opam install cohttp-lwt-unix uri yojson`
2. Uncomment the real HTTP code in `lib/http_client.ml`
3. Switch from MockClient to RealHttpClient

## Architecture

```
┌─────────────────────────────────────────────────┐
│  Multi-Consensus Client                         │
│  (Uses CLIENT interface)                        │
└─────────────────┬───────────────────────────────┘
                  │
                  │ Uses CLIENT interface
                  │
        ┌─────────┴──────────┐
        │                    │
┌───────▼────────┐  ┌────────▼──────────┐
│  MockClient    │  │  RealHttpClient   │
│  (Testing)     │  │  (Production)     │
└────────────────┘  └───────────────────┘
                            │
                            │ HTTP JSON-RPC
                            │
                    ┌───────▼────────┐
                    │  Helios Node   │
                    │  (Port 8545)   │
                    └────────────────┘
```

## Switching Between Mock and Real Client

### Current (Mock Client)

<augment_code_snippet path="lib/helios_client.ml" mode="EXCERPT">
````ocaml
(** Default HTTP client - can be switched between Mock and Real *)
module HttpClient = MockClient  (* Change to Http_client.RealHttpClient for real HTTP calls *)
````
</augment_code_snippet>

### For Production (Real HTTP Client)

Change line 154 in `lib/helios_client.ml`:

```ocaml
module HttpClient = Http_client.RealHttpClient
```

## Enabling Real HTTP Calls

### Step 1: Install Dependencies

```bash
opam install cohttp-lwt-unix uri yojson
```

### Step 2: Update `lib/dune`

```lisp
(library
 (name helios_consensus)
 (public_name helios_consensus)
 (modules types consensus applicative helios_client http_client multi_consensus_client helios_process_manager helios_consensus)
 (libraries lwt lwt.unix cohttp-lwt-unix uri yojson)  # Add these
 (preprocess (pps lwt_ppx)))
```

### Step 3: Implement Real HTTP in `lib/http_client.ml`

Replace the mock implementation in `make_rpc_call`:

```ocaml
let make_rpc_call t method_name params =
  let%lwt () = check_closed t in
  
  (* Real HTTP call *)
  let uri = Uri.of_string t.endpoint.url in
  let body_str = make_request method_name params in
  let body = Cohttp_lwt.Body.of_string body_str in
  let headers = Cohttp.Header.of_list [
    ("Content-Type", "application/json");
  ] in
  
  try%lwt
    let%lwt (resp, body) = Cohttp_lwt_unix.Client.post ~body ~headers uri in
    let status = Cohttp.Response.status resp in
    
    if Cohttp.Code.code_of_status status = 200 then
      let%lwt body_str = Cohttp_lwt.Body.to_string body in
      Lwt.return (parse_response body_str)
    else
      Lwt.return (Error (Printf.sprintf "HTTP %d" (Cohttp.Code.code_of_status status)))
  with
  | Unix.Unix_error (err, _, _) ->
      Lwt.return (Error (Printf.sprintf "Network error: %s" (Unix.error_message err)))
  | e ->
      Lwt.return (Error (Printf.sprintf "Error: %s" (Printexc.to_string e)))
```

### Step 4: Improve JSON Parsing with Yojson

Replace the simple `parse_response` function:

```ocaml
let parse_response body =
  try
    let json = Yojson.Safe.from_string body in
    match json with
    | `Assoc fields ->
        (match List.assoc_opt "result" fields with
         | Some result -> Ok (Yojson.Safe.to_string result)
         | None ->
             match List.assoc_opt "error" fields with
             | Some (`Assoc err_fields) ->
                 let msg = match List.assoc_opt "message" err_fields with
                   | Some (`String s) -> s
                   | _ -> "Unknown error"
                 in
                 Error (Printf.sprintf "RPC error: %s" msg)
             | _ -> Error "No result or error in response")
    | _ -> Error "Invalid JSON-RPC response"
  with
  | Yojson.Json_error msg -> Error (Printf.sprintf "JSON parse error: %s" msg)
  | e -> Error (Printf.sprintf "Parse error: %s" (Printexc.to_string e))
```

### Step 5: Switch to RealHttpClient

In `lib/helios_client.ml`:

```ocaml
module HttpClient = Http_client.RealHttpClient
```

### Step 6: Rebuild

```bash
dune clean && dune build
```

## Testing Real HTTP Client

### With Local Helios Nodes

```bash
# Start 3 Helios nodes on different ports
helios --rpc-port 8546 &
helios --rpc-port 8547 &
helios --rpc-port 8548 &
```

### Test with Example

```ocaml
let () = Lwt_main.run begin
  let endpoints = [
    Helios_consensus.make_endpoint ~url:"http://localhost:8546" ~name:"node-1" ();
    Helios_consensus.make_endpoint ~url:"http://localhost:8547" ~name:"node-2" ();
    Helios_consensus.make_endpoint ~url:"http://localhost:8548" ~name:"node-3" ();
  ] in
  
  let%lwt client = Helios_consensus.create endpoints in
  let%lwt (result, stats) = Helios_consensus.block_number client in
  
  match result with
  | Consensus value ->
      Printf.printf "✓ Block number: %Ld (%.0f%% consensus)\n" 
        value (stats.agreement_ratio *. 100.0);
      Lwt.return_unit
  | _ ->
      Printf.printf "✗ No consensus\n";
      Lwt.return_unit
end
```

## JSON-RPC Methods Supported

All 33 Ethereum JSON-RPC methods are implemented:

### Account Methods
- `eth_getBalance`
- `eth_getTransactionCount` (nonce)
- `eth_getCode`
- `eth_getStorageAt`

### Transaction Methods
- `eth_call`
- `eth_estimateGas`
- `eth_sendRawTransaction`
- `eth_getTransactionReceipt`
- `eth_getTransactionByHash`
- `eth_getTransactionByBlockHashAndIndex`
- `eth_getTransactionByBlockNumberAndIndex`

### Block Methods
- `eth_blockNumber`
- `eth_getBlockByNumber`
- `eth_getBlockByHash`
- `eth_getBlockReceipts`
- `eth_getBlockTransactionCountByNumber`
- `eth_getBlockTransactionCountByHash`

### Gas & Fee Methods
- `eth_gasPrice`
- `eth_maxPriorityFeePerGas`
- `eth_blobBaseFee`

### Network Methods
- `eth_chainId`
- `eth_syncing`
- `eth_coinbase`
- `web3_clientVersion`

### Filter Methods
- `eth_getLogs`
- `eth_newFilter`
- `eth_newBlockFilter`
- `eth_newPendingTransactionFilter`
- `eth_getFilterChanges`
- `eth_getFilterLogs`
- `eth_uninstallFilter`

### Proof Methods
- `eth_getProof`

## Error Handling

The HTTP client handles various error scenarios:

1. **Network errors** - Connection refused, timeout, DNS failure
2. **HTTP errors** - 4xx, 5xx status codes
3. **JSON-RPC errors** - Error responses from the node
4. **Parse errors** - Invalid JSON responses
5. **Client closed** - Attempting to use a closed client

All errors are propagated as `Lwt.t` failures and caught by the consensus layer.

## Performance Considerations

### Timeouts

Configure per-endpoint timeouts:

```ocaml
let endpoint = Helios_consensus.make_endpoint 
  ~url:"http://localhost:8546" 
  ~name:"node-1"
  ~timeout:5.0  (* 5 second timeout *)
  ()
```

### Parallel Execution

The multi-consensus client executes all RPC calls in parallel using `Lwt.join`:

```ocaml
(* All 3 nodes queried simultaneously *)
let%lwt responses = Lwt.join [
  call_node_1 ();
  call_node_2 ();
  call_node_3 ();
] in
```

### Connection Pooling

For production, consider implementing connection pooling in the HTTP client to reuse TCP connections.

## Current Implementation Status

| Component | Status | Notes |
|-----------|--------|-------|
| CLIENT interface | ✅ Complete | All 33 methods defined |
| MockClient | ✅ Complete | Fully functional for testing |
| RealHttpClient structure | ✅ Complete | All methods implemented |
| HTTP calls | ⚠️ Simulated | Needs cohttp-lwt-unix |
| JSON parsing | ⚠️ Basic | Needs yojson for production |
| Error handling | ✅ Complete | All error types handled |
| Timeouts | ⚠️ Pending | Needs implementation |

## Next Steps

1. **Install dependencies**: `opam install cohttp-lwt-unix uri yojson`
2. **Implement real HTTP**: Uncomment code in `make_rpc_call`
3. **Add timeout support**: Use `Lwt.pick` with `Lwt_unix.timeout`
4. **Improve JSON parsing**: Use Yojson for robust parsing
5. **Add connection pooling**: Reuse HTTP connections
6. **Test with real Helios nodes**: Verify against live nodes

## See Also

- **`lib/http_client.ml`** - HTTP client implementation
- **`lib/helios_client.ml`** - CLIENT interface and MockClient
- **`examples/simple_example.ml`** - Usage example
- **`test/test_multi_client.ml`** - Client tests

