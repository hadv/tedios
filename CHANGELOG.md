# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2025-10-16

### Added

#### Core Features
- Multi-consensus client wrapper for Helios light client
- 2/3 majority consensus algorithm implementation
- Support for multiple consensus RPC endpoints
- Parallel execution of RPC calls using Lwt
- Comprehensive error handling (Success/Failure/Timeout)
- Detailed consensus statistics tracking

#### Architecture
- Applicative functor interface for composable operations
- `LwtApplicative` for sequential execution
- `ParallelApplicative` for concurrent execution
- `ParallelTraverse` for parallel list operations
- Functor-based client design (`Make(Client) -> MultiClient`)

#### Type System
- `endpoint` type for RPC endpoint configuration
- `block_header` type for Ethereum block headers
- `execution_payload` type for execution layer data
- `client_response<'a>` ADT for individual responses
- `consensus_result<'a>` ADT for consensus outcomes
- `consensus_stats` type for operation statistics

#### Client Operations
- `get_block_header`: Fetch block header with consensus
- `get_execution_payload`: Fetch execution payload with consensus
- `call_contract`: Call smart contract with consensus
- `get_balance`: Get account balance with consensus
- `close`: Cleanup client resources

#### HTTP Client
- JSON-RPC 2.0 protocol implementation
- Per-request timeout handling
- Automatic error parsing
- Connection management

#### Testing
- Unit tests for consensus algorithm
  - Unanimous consensus
  - 2/3 majority scenarios
  - No consensus cases
  - Insufficient responses
  - Edge cases (exact 2/3 threshold)
- Integration tests with mock clients
  - Parallel execution timing
  - Endpoint validation
  - Error handling

#### Examples
- `basic_usage.ml`: Simple consensus operations
- `advanced_usage.ml`: Advanced patterns including:
  - Consensus health monitoring
  - Batch operations
  - Retry with exponential backoff
  - Fallback strategies
  - Statistics aggregation

#### Documentation
- `README.md`: Main project documentation
- `QUICKSTART.md`: Getting started guide
- `ARCHITECTURE.md`: Detailed architecture documentation
- `PROJECT_SUMMARY.md`: Executive summary
- `CHANGELOG.md`: This file
- Inline code documentation with OCaml doc comments

#### Build System
- Dune build configuration
- Makefile for common tasks
- OPAM package definition
- Dependency management

#### Developer Tools
- `.gitignore` for OCaml projects
- MIT License
- GitHub-ready project structure

### Technical Details

#### Consensus Algorithm
- Two-level validation:
  1. Response threshold: ≥ 2/3 of total nodes must respond
  2. Agreement threshold: ≥ 2/3 of successful responses must agree
- Byzantine fault tolerance (tolerates up to 1/3 faulty nodes)
- Configurable equality functions for different data types

#### Performance
- Parallel execution using `Lwt.both` and `Lwt.join`
- Non-blocking I/O with cooperative multitasking
- Minimal memory footprint (stateless design)
- Time complexity: O(1) relative to number of nodes (parallel)

#### Security
- No single point of trust
- Distributed validation across multiple providers
- Cryptographic hash verification
- Timeout protection against slow/malicious nodes

### Dependencies

#### Runtime
- ocaml >= 4.14
- lwt >= 5.6.0
- lwt_ppx >= 2.1.0
- cohttp-lwt-unix >= 5.0.0
- yojson >= 2.0.0
- ppx_deriving >= 5.2
- ppx_deriving_yojson >= 3.7.0
- logs >= 0.7.0
- fmt >= 0.9.0

#### Build
- dune >= 3.7

### Known Limitations

- Requires at least 3 endpoints (enforced at runtime)
- Cannot protect against ≥ 2/3 compromised nodes
- No caching of consensus results
- No WebSocket support (HTTP only)
- No dynamic node management

### Future Work

See [PROJECT_SUMMARY.md](PROJECT_SUMMARY.md) for planned enhancements.

## [Unreleased]

### Planned for 0.2.0

- [ ] Weighted consensus (different trust levels per node)
- [ ] Consensus result caching
- [ ] Adaptive timeout adjustment
- [ ] Node health monitoring
- [ ] Metrics and observability

### Planned for 0.3.0

- [ ] WebSocket support for subscriptions
- [ ] Batch operation optimization
- [ ] Transaction broadcasting with consensus
- [ ] State proof verification

### Under Consideration

- [ ] Dynamic node management (add/remove at runtime)
- [ ] Fallback to simple majority (configurable)
- [ ] Custom consensus strategies
- [ ] Integration with other light clients

---

[0.1.0]: https://github.com/hadv/tedios/releases/tag/v0.1.0

