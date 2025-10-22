# Architecture Documentation

## Overview

This document describes the architecture of the Helios Multi-Consensus Client, an OCaml library that enhances the security of Helios light client by supporting multiple consensus RPC endpoints with 2/3 majority validation.

## Design Principles

1. **Security First**: Never trust a single source - require 2/3 majority agreement
2. **Functional Programming**: Leverage OCaml's type system and functional patterns
3. **Composability**: Use applicative functors for clean, composable concurrent operations
4. **Performance**: Execute all RPC calls in parallel using Lwt
5. **Extensibility**: Functor-based design allows easy customization

## Module Structure

```
lib/
├── types.ml                    # Core type definitions
├── applicative.ml              # Applicative functor implementations
├── consensus.ml                # Consensus logic and validation
├── helios_client.ml            # Single client implementations
├── multi_consensus_client.ml   # Multi-client wrapper with consensus
└── helios_consensus.ml         # Public API module
```

## Core Components

### 1. Types Module (`types.ml`)

Defines all core types used throughout the library:

- **`endpoint`**: Configuration for a single consensus RPC endpoint
- **`block_header`**: Ethereum block header data
- **`execution_payload`**: Execution layer payload
- **`client_response<'a>`**: Response from a single client (Success/Failure/Timeout)
- **`consensus_result<'a>`**: Result after consensus validation
- **`consensus_stats`**: Statistics about consensus operation

**Design Decision**: Using algebraic data types (ADTs) for responses and results provides:
- Exhaustive pattern matching
- Type-safe error handling
- Clear representation of all possible states

### 2. Applicative Module (`applicative.ml`)

Implements applicative functor pattern for composing concurrent operations.

#### Key Abstractions

```ocaml
module type APPLICATIVE = sig
  type 'a t
  val pure : 'a -> 'a t
  val apply : ('a -> 'b) t -> 'a t -> 'b t
  val map : ('a -> 'b) -> 'a t -> 'b t
  val map2 : ('a -> 'b -> 'c) -> 'a t -> 'b t -> 'c t
end
```

#### Implementations

1. **`LwtApplicative`**: Sequential execution (for testing/debugging)
2. **`ParallelApplicative`**: Parallel execution using `Lwt.both` and `Lwt.join`
3. **`ParallelTraverse`**: Parallel list operations using `Lwt_list.map_p`

**Design Decision**: Applicative functors provide:
- Composable concurrent operations
- Type-safe parallel execution
- Clear separation between sequential and parallel semantics

### 3. Consensus Module (`consensus.ml`)

Implements the core 2/3 majority consensus algorithm.

#### Algorithm

```
1. Extract successful responses from all client responses
2. Check if at least 2/3 of total nodes responded successfully
3. If yes, find the most common value among successful responses
4. Check if this value appears in at least 2/3 of successful responses
5. Return Consensus(value) if both conditions met, otherwise NoConsensus
```

#### Key Functions

- **`reach_consensus`**: Main consensus function
- **`count_occurrences`**: Count frequency of each unique value
- **`find_majority`**: Find the most common value
- **`has_two_thirds_majority`**: Check 2/3 threshold

**Design Decision**: Pure functional implementation:
- No side effects
- Easy to test
- Composable with other operations
- Generic over equality function (works with any type)

### 4. Helios Client Module (`helios_client.ml`)

Defines the interface for a single Helios client and provides HTTP implementation.

#### Client Interface

```ocaml
module type CLIENT = sig
  type t
  val create : endpoint -> t
  val get_block_header : t -> int64 -> block_header Lwt.t
  val get_execution_payload : t -> int64 -> execution_payload Lwt.t
  val call_contract : t -> address:string -> data:string -> string Lwt.t
  val get_balance : t -> address:string -> int64 Lwt.t
  val close : t -> unit Lwt.t
end
```

#### HTTP Implementation

- Uses `cohttp-lwt-unix` for HTTP requests
- Implements JSON-RPC 2.0 protocol
- Per-request timeout handling
- Automatic error parsing

**Design Decision**: Module signature allows:
- Easy mocking for tests
- Alternative implementations (WebSocket, IPC, etc.)
- Clear contract for client behavior

### 5. Multi-Consensus Client Module (`multi_consensus_client.ml`)

The core of the library - wraps multiple clients with consensus validation.

#### Functor Design

```ocaml
module Make (Client : CLIENT) : MULTI_CLIENT
```

This functor takes any `CLIENT` implementation and produces a `MULTI_CLIENT` with consensus.

#### Execution Flow

```
1. User calls operation (e.g., get_block_header)
2. Operation is mapped over all clients
3. All operations execute in parallel (using ParallelTraverse)
4. Responses are collected
5. Consensus algorithm is applied
6. Result and statistics are returned
```

#### Error Handling

Each client operation is wrapped with:
- Timeout handling (using `Lwt.pick`)
- Exception catching (using `Lwt.catch`)
- Logging of failures

**Design Decision**: Functor-based design provides:
- Testability (can use mock clients)
- Flexibility (can swap client implementations)
- Type safety (enforced by module signature)

## Data Flow

```
User Request
    ↓
Multi-Consensus Client
    ↓
[Client 1] [Client 2] [Client 3] ... (Parallel Execution)
    ↓           ↓           ↓
[Response 1] [Response 2] [Response 3]
    ↓           ↓           ↓
    └───────────┴───────────┘
              ↓
      Consensus Algorithm
              ↓
    [Consensus Result + Stats]
              ↓
         User Response
```

## Consensus Algorithm Details

### Two-Thirds Majority Rule

The algorithm requires two levels of 2/3 majority:

1. **Response Level**: At least 2/3 of total nodes must respond successfully
   - Example: With 3 nodes, at least 2 must respond successfully
   - Protects against network failures and node unavailability

2. **Agreement Level**: Among successful responses, at least 2/3 must agree
   - Example: With 3 successful responses, at least 2 must have the same value
   - Protects against Byzantine faults and data inconsistencies

### Mathematical Formulation

```
Let:
  N = total number of nodes
  S = number of successful responses
  A = number of nodes agreeing on value V

Consensus is achieved if:
  S ≥ ⌈2N/3⌉  AND  A ≥ ⌈2S/3⌉
```

### Example Scenarios

#### Scenario 1: Perfect Consensus (3 nodes)
```
Nodes: [A, A, A]
S = 3, A = 3
S ≥ 2 ✓, A ≥ 2 ✓
Result: Consensus(A) with 100% agreement
```

#### Scenario 2: Minimum Consensus (3 nodes)
```
Nodes: [A, A, B]
S = 3, A = 2
S ≥ 2 ✓, A ≥ 2 ✓
Result: Consensus(A) with 66.7% agreement
```

#### Scenario 3: No Consensus - Split Vote (3 nodes)
```
Nodes: [A, B, C]
S = 3, A = 1
S ≥ 2 ✓, A ≥ 2 ✗
Result: NoConsensus
```

#### Scenario 4: Insufficient Responses (3 nodes)
```
Nodes: [A, Timeout, Failure]
S = 1
S ≥ 2 ✗
Result: InsufficientResponses(1)
```

#### Scenario 5: Five Nodes
```
Nodes: [A, A, A, B, Timeout]
S = 4, A = 3
S ≥ 4 ✓, A ≥ 3 ✓
Result: Consensus(A) with 75% agreement
```

## Concurrency Model

### Lwt Promises

All I/O operations return `Lwt.t` promises:
- Non-blocking I/O
- Cooperative multitasking
- Efficient resource usage

### Parallel Execution

Multiple strategies for parallel execution:

1. **`Lwt.both`**: Execute 2 operations in parallel
2. **`Lwt.join`**: Execute N operations in parallel
3. **`Lwt_list.map_p`**: Map function over list in parallel
4. **`Lwt.pick`**: Race multiple operations (used for timeouts)

### Timeout Handling

Each operation has a timeout:
```ocaml
let timeout_promise = 
  let%lwt () = Lwt_unix.sleep endpoint.timeout in
  Lwt.return Timeout
in
let operation_promise = (* actual operation *) in
Lwt.pick [operation_promise; timeout_promise]
```

## Type Safety

### Phantom Types

The library uses parametric polymorphism for type-safe consensus:

```ocaml
type 'a consensus_result =
  | Consensus of 'a
  | NoConsensus of string
  | InsufficientResponses of int
```

This ensures:
- `block_header consensus_result` can only contain `block_header`
- Type errors caught at compile time
- No runtime type confusion

### Equality Functions

Consensus requires comparing values for equality:

```ocaml
module Equality = struct
  let block_header (h1 : block_header) (h2 : block_header) : bool =
    h1.hash = h2.hash && h1.number = h2.number && h1.state_root = h2.state_root
end
```

**Design Decision**: Explicit equality functions:
- Control over what "equal" means for each type
- Can ignore non-critical fields
- Clear semantics for consensus

## Error Handling

### Three-Level Error Model

1. **Client Level**: Individual client failures
   - Network errors
   - Timeouts
   - Invalid responses

2. **Consensus Level**: Consensus failures
   - Insufficient responses
   - No agreement among nodes

3. **Application Level**: User-facing errors
   - Invalid parameters
   - Configuration errors

### Error Propagation

```
Client Error → client_response (Failure/Timeout)
    ↓
Consensus Error → consensus_result (NoConsensus/InsufficientResponses)
    ↓
Application Error → Lwt.fail_with or Result type
```

## Performance Considerations

### Parallel Execution

All RPC calls execute in parallel:
- Time complexity: O(1) relative to number of nodes
- Network latency: max(latencies), not sum(latencies)

### Memory Usage

- Responses stored temporarily during consensus
- Clients maintain minimal state
- No caching (stateless design)

### Optimization Opportunities

1. **Early termination**: Could stop once 2/3 consensus is reached
2. **Caching**: Cache recent block headers
3. **Connection pooling**: Reuse HTTP connections
4. **Adaptive timeouts**: Adjust based on historical performance

## Testing Strategy

### Unit Tests

- Pure functions (consensus logic)
- Isolated components
- Property-based testing for consensus algorithm

### Integration Tests

- Mock client implementations
- Parallel execution timing
- Error scenarios

### Example Tests

```ocaml
(* Test unanimous consensus *)
let responses = [Success(A); Success(A); Success(A)]
assert (reach_consensus eq responses = Consensus(A))

(* Test 2/3 majority *)
let responses = [Success(A); Success(A); Success(B)]
assert (reach_consensus eq responses = Consensus(A))
```

## Security Considerations

### Byzantine Fault Tolerance

The 2/3 majority rule provides Byzantine fault tolerance:
- Can tolerate up to 1/3 malicious or faulty nodes
- Requires at least 3 nodes (minimum for 2/3 consensus)

### Attack Scenarios

1. **Single Node Compromise**: Attacker controls 1 node
   - Impact: None (2 honest nodes still form consensus)

2. **Minority Compromise**: Attacker controls < 1/3 nodes
   - Impact: None (honest majority prevails)

3. **Majority Compromise**: Attacker controls ≥ 2/3 nodes
   - Impact: Attacker can force consensus on malicious data
   - Mitigation: Choose diverse, independent node operators

### Recommendations

1. Use at least 3 nodes (5+ recommended for production)
2. Choose nodes from different operators/jurisdictions
3. Monitor consensus statistics for anomalies
4. Implement alerting for low agreement ratios

## Future Enhancements

### Potential Features

1. **Weighted Consensus**: Different trust levels for different nodes
2. **Dynamic Node Management**: Add/remove nodes at runtime
3. **Consensus Caching**: Cache recent consensus results
4. **Adaptive Timeouts**: Learn optimal timeouts per node
5. **Health Monitoring**: Track node reliability over time
6. **Fallback Strategies**: Configurable behavior when consensus fails

### API Extensions

1. **Subscription Support**: WebSocket-based subscriptions
2. **Batch Operations**: Optimize multiple requests
3. **Transaction Submission**: Consensus for transaction broadcasting
4. **State Proofs**: Verify state with consensus

## Conclusion

The Helios Multi-Consensus Client provides a secure, type-safe, and performant solution for interacting with multiple Helios consensus nodes. The architecture leverages OCaml's strengths:

- **Type Safety**: Compile-time guarantees
- **Functional Programming**: Pure, composable functions
- **Concurrency**: Efficient parallel execution with Lwt
- **Modularity**: Functor-based extensibility

The 2/3 majority consensus algorithm ensures Byzantine fault tolerance while maintaining good performance through parallel execution.

