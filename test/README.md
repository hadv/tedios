# Tests

This directory contains unit tests for the Helios multi-consensus library.

## Test Suites

### 1. Consensus Algorithm Tests (`test_consensus.ml`)

Tests the core consensus algorithm logic.

**What it tests:**
- All nodes agree (100% consensus)
- 2/3 nodes agree (67% consensus)
- All nodes disagree (no consensus)
- Insufficient responses (< 2/3 nodes respond)
- Exact 2/3 threshold
- 5 nodes scenario
- All nodes fail

**Run:**
```bash
dune test test/test_consensus.exe
```

**Expected output:**
```
╔════════════════════════════════════════════════════╗
║  Consensus Algorithm Tests                        ║
╚════════════════════════════════════════════════════╝

Test: All 3 nodes agree (100% consensus)...
  ✓ Consensus achieved: 18000000

Test: 2 out of 3 nodes agree (67% consensus)...
  ✓ Consensus achieved: 18000000

[... more tests ...]

Passed: 7/7 tests

✅ All tests passed!
```

### 2. Multi-Consensus Client Tests (`test_multi_client.ml`)

Tests the multi-consensus client wrapper using a mock client.

**What it tests:**
- All nodes agree scenario
- Get balance with consensus
- Client lifecycle (create/close)

**Run:**
```bash
dune test test/test_multi_client.exe
```

**Expected output:**
```
╔════════════════════════════════════════════════════╗
║  Multi-Consensus Client Tests                     ║
╚════════════════════════════════════════════════════╝

Test: All 3 nodes agree...
  ✓ Consensus: 18000000 (100%)

Test: Get balance with consensus...
  ✓ Balance: 1000000000000000000 wei (100% consensus)

Test: Client lifecycle (create/close)...
  ✓ Client created and closed successfully

Passed: 3/3 tests

✅ All tests passed!
```

## Running All Tests

```bash
# Run all tests
dune runtest

# Run tests with verbose output
dune runtest --verbose

# Run specific test
dune test test/test_consensus.exe
dune test test/test_multi_client.exe
```

## Test Structure

### Consensus Algorithm Tests

```ocaml
(** Test: All nodes agree (100% consensus) *)
let test_all_agree () =
  let responses = [
    Types.Success 18000000L;
    Types.Success 18000000L;
    Types.Success 18000000L;
  ] in
  
  let (result, _stats) = Consensus.reach_consensus Consensus.Equality.int64 responses in
  
  match result with
  | Consensus value ->
      assert (value = 18000000L);
      Printf.printf "  ✓ Consensus achieved: %Ld\n" value;
      true
  | _ ->
      Printf.printf "  ✗ Expected consensus\n";
      false
```

### Multi-Client Tests

```ocaml
(** Test: All nodes agree *)
let test_all_agree () =
  Lwt_main.run begin
    let endpoints = [
      make_endpoint ~url:"http://node1" ~name:"node-1" ();
      make_endpoint ~url:"http://node2" ~name:"node-2" ();
      make_endpoint ~url:"http://node3" ~name:"node-3" ();
    ] in
    
    let%lwt client = TestMultiClient.create endpoints in
    let%lwt (result, stats) = TestMultiClient.block_number client in
    let%lwt () = TestMultiClient.close client in
    
    match result with
    | Consensus value ->
        assert (value = 18000000L);
        assert (stats.consensus_achieved);
        Lwt.return true
    | _ ->
        Lwt.return false
  end
```

## Mock Client

The tests use a mock client implementation that simulates Helios client behavior:

```ocaml
module MockClient : Helios_client.CLIENT = struct
  type t = {
    _endpoint: endpoint;
    mutable closed: bool;
  }
  
  let create endpoint = {
    _endpoint = endpoint;
    closed = false;
  }
  
  let block_number t =
    let%lwt () = check_closed t in
    Lwt.return 18000000L
  
  let get_balance t ~address:_ ~block:_ =
    let%lwt () = check_closed t in
    Lwt.return 1000000000000000000L
  
  (* ... other methods ... *)
end
```

## Test Coverage

| Component | Coverage | Tests |
|-----------|----------|-------|
| Consensus Algorithm | ✅ Complete | 7 tests |
| Multi-Client Wrapper | ✅ Basic | 3 tests |
| Process Manager | ⚠️ Pending | - |
| HTTP Server | ⚠️ Pending | - |

## Adding New Tests

### 1. Create a new test file

```ocaml
(** test/test_my_feature.ml *)

let test_something () =
  Printf.printf "Test: Something...\n";
  (* test logic *)
  true

let () =
  let tests = [
    ("Something", test_something);
  ] in
  
  let results = List.map (fun (name, test) -> (name, test ())) tests in
  let passed = List.filter snd results |> List.length in
  
  if passed = List.length results then exit 0 else exit 1
```

### 2. Add to `dune` file

```lisp
(test
 (name test_my_feature)
 (modules test_my_feature)
 (libraries helios_consensus lwt lwt.unix)
 (preprocess (pps lwt_ppx)))
```

### 3. Run the test

```bash
dune test test/test_my_feature.exe
```

## Continuous Integration

These tests can be integrated into CI/CD pipelines:

```yaml
# .github/workflows/test.yml
name: Tests

on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v2
      - name: Setup OCaml
        uses: ocaml/setup-ocaml@v2
        with:
          ocaml-compiler: 4.14.x
      - name: Install dependencies
        run: opam install . --deps-only --with-test
      - name: Build
        run: opam exec -- dune build
      - name: Run tests
        run: opam exec -- dune runtest
```

## Test Results

All tests currently pass:

```
✅ test_consensus: 7/7 tests passed
✅ test_multi_client: 3/3 tests passed
```

## Future Tests

Planned test additions:

1. **Process Manager Tests**
   - Start/stop Helios processes
   - Auto-restart functionality
   - Cluster management

2. **HTTP Server Tests**
   - JSON-RPC request/response
   - Error handling
   - Multiple concurrent requests

3. **Integration Tests**
   - End-to-end with real Helios instances
   - Network failure scenarios
   - Performance benchmarks

4. **Property-Based Tests**
   - QuickCheck-style testing
   - Consensus invariants
   - Byzantine fault tolerance properties

## See Also

- **Examples:** `../examples/` - Working examples
- **Library:** `../lib/` - Core implementation
- **Documentation:** `../README.md` - Project overview

