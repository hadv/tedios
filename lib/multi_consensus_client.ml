(** Multi-consensus Helios client wrapper *)

open Types

module type MULTI_CLIENT = sig
  type t
  
  val create : endpoint list -> t Lwt.t
  val block_number : t -> (int64 consensus_result * consensus_stats) Lwt.t
  val get_balance : t -> address:string -> block:Helios_client.block_tag -> (int64 consensus_result * consensus_stats) Lwt.t
  val close : t -> unit Lwt.t
  val get_endpoints : t -> endpoint list
  val get_stats : t -> consensus_stats option
end

(** Functor to create multi-consensus client from single client implementation *)
module Make (Client : Helios_client.CLIENT) : MULTI_CLIENT = struct
  type t = {
    clients: (endpoint * Client.t) list;
    mutable last_stats: consensus_stats option;
  }
  
  let create endpoints =
    if List.length endpoints < 3 then
      Lwt.fail_with "At least 3 endpoints required for 2/3 consensus"
    else
      let clients = List.map (fun ep -> (ep, Client.create ep)) endpoints in
      Lwt.return { clients; last_stats = None }
  
  let get_endpoints t = List.map fst t.clients
  
  let get_stats t = t.last_stats
  
  (** Execute operation on single client with error handling *)
  let execute_with_timeout (endpoint, client) operation =
    Lwt.catch
      (fun () ->
         let timeout_promise =
           let%lwt () = Lwt_unix.sleep endpoint.timeout in
           Lwt.return Timeout
         in
         let operation_promise =
           let%lwt result = operation client in
           Lwt.return (Success result)
         in
         Lwt.pick [operation_promise; timeout_promise]
      )
      (fun exn ->
         Printf.eprintf "Warning: Client %s failed: %s\n%!"
           endpoint.name (Printexc.to_string exn);
         Lwt.return (Failure (Printexc.to_string exn))
      )
  
  (** Execute operation on all clients in parallel and reach consensus *)
  let execute_with_consensus t eq operation =
    let operations = List.map
      (fun client_pair -> execute_with_timeout client_pair operation)
      t.clients
    in

    let%lwt responses = Applicative.ParallelTraverse.sequence operations in

    let (result, stats) = Consensus.reach_consensus eq responses in
    t.last_stats <- Some stats;

    Printf.printf "Info: Consensus stats: %s\n%!" (show_consensus_stats stats);

    Lwt.return (result, stats)
  
  let block_number t =
    execute_with_consensus t
      Consensus.Equality.int64
      (fun client -> Client.block_number client)

  let get_balance t ~address ~block =
    execute_with_consensus t
      Consensus.Equality.int64
      (fun client -> Client.get_balance client ~address ~block)
  
  let close t =
    Lwt_list.iter_p (fun (_, client) -> Client.close client) t.clients
end

(** Default multi-consensus client using HTTP *)
module HttpMultiClient = Make(Helios_client.HttpClient)

