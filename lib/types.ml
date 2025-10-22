(** Core types for Helios consensus client *)

(** Consensus RPC endpoint configuration *)
type endpoint = {
  url: string;
  name: string;
  timeout: float; (* timeout in seconds *)
}

(** Block header data from Helios *)
type block_header = {
  number: int64;
  hash: string;
  parent_hash: string;
  timestamp: int64;
  state_root: string;
  transactions_root: string;
  receipts_root: string;
}

(** Execution payload *)
type execution_payload = {
  block_number: int64;
  block_hash: string;
  transactions: string list;
  state_root: string;
}

(** Response from a single consensus client *)
type 'a client_response =
  | Success of 'a
  | Failure of string
  | Timeout

(** Consensus result after aggregating multiple responses *)
type 'a consensus_result =
  | Consensus of 'a  (* 2/3+ nodes agree *)
  | NoConsensus of string  (* Failed to reach consensus *)
  | InsufficientResponses of int  (* Not enough successful responses *)

(** Statistics about consensus operation *)
type consensus_stats = {
  total_nodes: int;
  successful_responses: int;
  failed_responses: int;
  timeout_responses: int;
  consensus_achieved: bool;
  agreement_ratio: float;
}

(** Show functions for debugging *)
let show_consensus_stats stats =
  Printf.sprintf
    "{ total_nodes=%d; successful=%d; failed=%d; timeouts=%d; consensus=%b; agreement=%.2f }"
    stats.total_nodes
    stats.successful_responses
    stats.failed_responses
    stats.timeout_responses
    stats.consensus_achieved
    stats.agreement_ratio

