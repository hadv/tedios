(** Main module exposing the public API *)

module Types = Types
module Consensus = Consensus
module Applicative = Applicative
module Helios_client = Helios_client
module Http_client = Http_client
module Multi_consensus_client = Multi_consensus_client
module Helios_process_manager = Helios_process_manager

(** Re-export commonly used types *)
type endpoint = Types.endpoint = {
  url: string;
  name: string;
  timeout: float;
}

type block_header = Types.block_header = {
  number: int64;
  hash: string;
  parent_hash: string;
  timestamp: int64;
  state_root: string;
  transactions_root: string;
  receipts_root: string;
}

type execution_payload = Types.execution_payload = {
  block_number: int64;
  block_hash: string;
  transactions: string list;
  state_root: string;
}

type 'a consensus_result = 'a Types.consensus_result =
  | Consensus of 'a
  | NoConsensus of string
  | InsufficientResponses of int

type consensus_stats = Types.consensus_stats = {
  total_nodes: int;
  successful_responses: int;
  failed_responses: int;
  timeout_responses: int;
  consensus_achieved: bool;
  agreement_ratio: float;
}

(** Re-export the main client module *)
module Client = Multi_consensus_client.HttpMultiClient

(** Helper function to create a client *)
let create endpoints = Client.create endpoints

(** Convenience functions *)
let block_number = Client.block_number
let get_balance = Client.get_balance

(** Helper to create endpoint *)
let make_endpoint ~url ~name ?(timeout=10.0) () : endpoint =
  { url; name; timeout }

