(** Individual Helios client interface with full RPC API support *)

open Types

(** Block tag for specifying which block to query *)
type block_tag = 
  | Latest
  | Finalized
  | Safe
  | Earliest
  | Number of int64

(** Call options for eth_call and eth_estimateGas *)
type call_opts = {
  from: string option;
  to_addr: string;
  gas: int64 option;
  gas_price: int64 option;
  value: int64 option;
  data: string option;
}

(** Filter for eth_getLogs *)
type log_filter = {
  from_block: block_tag option;
  to_block: block_tag option;
  address: string list option;
  topics: string list option list option;
}

(** Module signature for a single Helios client.
    Provides all RPC methods supported by Helios. *)
module type CLIENT = sig
  type t
  
  (** Client lifecycle *)
  val create : endpoint -> t
  val close : t -> unit Lwt.t
  
  (** Account methods *)
  val get_balance : t -> address:string -> block:block_tag -> int64 Lwt.t
  val get_nonce : t -> address:string -> block:block_tag -> int64 Lwt.t
  val get_code : t -> address:string -> block:block_tag -> string Lwt.t
  val get_storage_at : t -> address:string -> slot:string -> block:block_tag -> string Lwt.t
  
  (** Transaction methods *)
  val call : t -> opts:call_opts -> block:block_tag -> string Lwt.t
  val estimate_gas : t -> opts:call_opts -> int64 Lwt.t
  val send_raw_transaction : t -> bytes:string -> string Lwt.t
  val get_transaction_receipt : t -> hash:string -> string Lwt.t
  val get_transaction_by_hash : t -> hash:string -> string Lwt.t
  val get_transaction_by_block_hash_and_index : t -> hash:string -> index:int64 -> string Lwt.t
  val get_transaction_by_block_number_and_index : t -> block:block_tag -> index:int64 -> string Lwt.t
  
  (** Block methods *)
  val get_block_by_number : t -> block:block_tag -> full_tx:bool -> block_header Lwt.t
  val get_block_by_hash : t -> hash:string -> full_tx:bool -> block_header Lwt.t
  val get_block_receipts : t -> block:block_tag -> string list Lwt.t
  val get_block_transaction_count_by_hash : t -> hash:string -> int64 Lwt.t
  val get_block_transaction_count_by_number : t -> block:block_tag -> int64 Lwt.t
  val block_number : t -> int64 Lwt.t
  
  (** Gas and fee methods *)
  val gas_price : t -> int64 Lwt.t
  val max_priority_fee_per_gas : t -> int64 Lwt.t
  val blob_base_fee : t -> block:block_tag -> int64 Lwt.t
  
  (** Chain info methods *)
  val chain_id : t -> int64 Lwt.t
  val syncing : t -> bool Lwt.t
  val get_coinbase : t -> string Lwt.t
  val client_version : t -> string Lwt.t
  
  (** Log and filter methods *)
  val get_logs : t -> filter:log_filter -> string list Lwt.t
  val new_filter : t -> filter:log_filter -> string Lwt.t
  val new_block_filter : t -> string Lwt.t
  val new_pending_transaction_filter : t -> string Lwt.t
  val get_filter_changes : t -> filter_id:string -> string list Lwt.t
  val get_filter_logs : t -> filter_id:string -> string list Lwt.t
  
  (** Proof methods *)
  val get_proof : t -> address:string -> slots:string list -> block:block_tag -> string Lwt.t
  
  (** Legacy compatibility methods *)
  val get_block_header : t -> int64 -> block_header Lwt.t
  val get_execution_payload : t -> int64 -> execution_payload Lwt.t
end

(** Mock client - stub implementations for all RPC methods *)
module MockClient : CLIENT = struct
  type t = { endpoint: endpoint; mutable closed: bool }
  let create endpoint = { endpoint; closed = false }
  let _get_endpoint t = t.endpoint  (* Keep endpoint field for future use *)
  let check_closed t = if t.closed then Lwt.fail_with "Client is closed" else Lwt.return_unit
  let close t = t.closed <- true; Lwt.return_unit
  let delay () = Lwt_unix.sleep 0.05
  
  let get_balance t ~address:_ ~block:_ = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return 1000000000000000000L
  let get_nonce t ~address:_ ~block:_ = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return 42L
  let get_code t ~address:_ ~block:_ = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return "0x6080604052..."
  let get_storage_at t ~address:_ ~slot:_ ~block:_ = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return ("0x" ^ String.make 64 '0')
  let call t ~opts:_ ~block:_ = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return "0x0000000000000000000000000000000000000000000000000000000000000001"
  let estimate_gas t ~opts:_ = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return 21000L
  let send_raw_transaction t ~bytes:_ = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return ("0x" ^ String.make 64 'a')
  let get_transaction_receipt t ~hash:_ = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return "{\"status\":\"0x1\"}"
  let get_transaction_by_hash t ~hash:_ = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return "{\"hash\":\"0x...\"}"
  let get_transaction_by_block_hash_and_index t ~hash:_ ~index:_ = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return "{}"
  let get_transaction_by_block_number_and_index t ~block:_ ~index:_ = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return "{}"
  
  let get_block_by_number t ~block:_ ~full_tx:_ =
    let%lwt () = check_closed t in let%lwt () = delay () in
    Lwt.return { number = 1L; hash = "0x" ^ String.make 64 '1'; parent_hash = "0x" ^ String.make 64 '0';
                 timestamp = Int64.of_float (Unix.time ()); state_root = "0x" ^ String.make 64 '0';
                 transactions_root = "0x" ^ String.make 64 '0'; receipts_root = "0x" ^ String.make 64 '0' }
  
  let get_block_by_hash t ~hash:_ ~full_tx:_ =
    let%lwt () = check_closed t in let%lwt () = delay () in
    Lwt.return { number = 1L; hash = "0x" ^ String.make 64 '1'; parent_hash = "0x" ^ String.make 64 '0';
                 timestamp = Int64.of_float (Unix.time ()); state_root = "0x" ^ String.make 64 '0';
                 transactions_root = "0x" ^ String.make 64 '0'; receipts_root = "0x" ^ String.make 64 '0' }
  
  let get_block_receipts t ~block:_ = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return []
  let get_block_transaction_count_by_hash t ~hash:_ = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return 10L
  let get_block_transaction_count_by_number t ~block:_ = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return 10L
  let block_number t = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return 1000000L
  let gas_price t = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return 20000000000L
  let max_priority_fee_per_gas t = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return 1500000000L
  let blob_base_fee t ~block:_ = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return 1L
  let chain_id t = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return 1L
  let syncing t = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return false
  let get_coinbase t = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return ("0x" ^ String.make 40 '0')
  let client_version t = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return "Helios/v0.1.0/ocaml"
  let get_logs t ~filter:_ = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return []
  let new_filter t ~filter:_ = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return ("0x" ^ String.make 64 'f')
  let new_block_filter t = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return ("0x" ^ String.make 64 'b')
  let new_pending_transaction_filter t = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return ("0x" ^ String.make 64 'p')
  let get_filter_changes t ~filter_id:_ = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return []
  let get_filter_logs t ~filter_id:_ = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return []
  let get_proof t ~address:_ ~slots:_ ~block:_ = let%lwt () = check_closed t in let%lwt () = delay () in Lwt.return "{\"balance\":\"0x0\"}"
  
  let get_block_header t block_number =
    let%lwt () = check_closed t in let%lwt () = delay () in
    Lwt.return { number = block_number; hash = Printf.sprintf "0x%s%Lx" (String.make 56 '0') block_number;
                 parent_hash = "0x" ^ String.make 64 '0'; timestamp = Int64.of_float (Unix.time ());
                 state_root = "0x" ^ String.make 64 '0'; transactions_root = "0x" ^ String.make 64 '0';
                 receipts_root = "0x" ^ String.make 64 '0' }
  
  let get_execution_payload t block_number =
    let%lwt () = check_closed t in let%lwt header = get_block_header t block_number in
    Lwt.return { block_number = header.number; block_hash = header.hash; transactions = []; state_root = header.state_root }
end

(** Default HTTP client - can be switched between Mock and Real *)
module HttpClient = MockClient  (* Change to Http_client.RealHttpClient for real HTTP calls *)
