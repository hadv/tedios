(**
 * Consensus Scenarios Example
 *
 * This example demonstrates different consensus scenarios:
 * - All nodes agree (100% consensus)
 * - 2/3 nodes agree (consensus achieved)
 * - All nodes disagree (no consensus)
 * - Insufficient responses (not enough nodes)
 *)

(** Create a mock client with configurable behavior *)
module MockClient : Helios_consensus.Helios_client.CLIENT = struct
  [@@@warning "-32"]  (* Suppress unused value warnings *)
  type t = {
    _endpoint: Helios_consensus.endpoint;
    mutable closed: bool;
  }

  let create endpoint = { _endpoint = endpoint; closed = false }
  
  let check_closed t = 
    if t.closed then Lwt.fail_with "Client is closed" else Lwt.return_unit
  
  let close t = t.closed <- true; Lwt.return_unit
  
  let delay () = Lwt_unix.sleep 0.01
  
  let block_number t =
    let%lwt () = check_closed t in
    let%lwt () = delay () in
    Lwt.return 18000000L

  let get_balance t ~address:_ ~block:_ =
    let%lwt () = check_closed t in
    let%lwt () = delay () in
    Lwt.return 1000000000000000000L
  
  (* Stub implementations for other required methods *)
  let get_nonce t ~address:_ ~block:_ = let%lwt () = check_closed t in Lwt.return 0L
  let get_code t ~address:_ ~block:_ = let%lwt () = check_closed t in Lwt.return ""
  let get_storage_at t ~address:_ ~slot:_ ~block:_ = let%lwt () = check_closed t in Lwt.return ""
  let call t ~opts:_ ~block:_ = let%lwt () = check_closed t in Lwt.return ""
  let estimate_gas t ~opts:_ = let%lwt () = check_closed t in Lwt.return 0L
  let send_raw_transaction t ~bytes:_ = let%lwt () = check_closed t in Lwt.return ""
  let get_transaction_receipt t ~hash:_ = let%lwt () = check_closed t in Lwt.return ""
  let get_transaction_by_hash t ~hash:_ = let%lwt () = check_closed t in Lwt.return ""
  let get_transaction_by_block_hash_and_index t ~hash:_ ~index:_ = let%lwt () = check_closed t in Lwt.return ""
  let get_transaction_by_block_number_and_index t ~block:_ ~index:_ = let%lwt () = check_closed t in Lwt.return ""
  let get_block_by_number t ~block:_ ~full_tx:_ =
    let%lwt () = check_closed t in
    Lwt.return {
      Helios_consensus.number = 0L;
      hash = "0x0";
      parent_hash = "0x0";
      timestamp = 0L;
      state_root = "0x0";
      transactions_root = "0x0";
      receipts_root = "0x0";
    }
  let get_block_by_hash t ~hash:_ ~full_tx:_ =
    let%lwt () = check_closed t in
    Lwt.return {
      Helios_consensus.number = 0L;
      hash = "0x0";
      parent_hash = "0x0";
      timestamp = 0L;
      state_root = "0x0";
      transactions_root = "0x0";
      receipts_root = "0x0";
    }
  let get_block_receipts t ~block:_ = let%lwt () = check_closed t in Lwt.return []
  let get_block_transaction_count_by_number t ~block:_ = let%lwt () = check_closed t in Lwt.return 0L
  let get_block_transaction_count_by_hash t ~hash:_ = let%lwt () = check_closed t in Lwt.return 0L
  let get_uncle_count_by_block_number t ~block:_ = let%lwt () = check_closed t in Lwt.return 0L
  let get_uncle_count_by_block_hash t ~hash:_ = let%lwt () = check_closed t in Lwt.return 0L
  let gas_price t = let%lwt () = check_closed t in Lwt.return 0L
  let max_priority_fee_per_gas t = let%lwt () = check_closed t in Lwt.return 0L
  let blob_base_fee t ~block:_ = let%lwt () = check_closed t in Lwt.return 0L
  let chain_id t = let%lwt () = check_closed t in Lwt.return 1L
  let syncing t = let%lwt () = check_closed t in Lwt.return false
  let get_coinbase t = let%lwt () = check_closed t in Lwt.return ""
  let client_version t = let%lwt () = check_closed t in Lwt.return "mock/1.0"
  let get_logs t ~filter:_ = let%lwt () = check_closed t in Lwt.return []
  let new_filter t ~filter:_ = let%lwt () = check_closed t in Lwt.return ""
  let new_block_filter t = let%lwt () = check_closed t in Lwt.return ""
  let new_pending_transaction_filter t = let%lwt () = check_closed t in Lwt.return ""
  let get_filter_changes t ~filter_id:_ = let%lwt () = check_closed t in Lwt.return []
  let get_filter_logs t ~filter_id:_ = let%lwt () = check_closed t in Lwt.return []
  let uninstall_filter t ~filter_id:_ = let%lwt () = check_closed t in Lwt.return true
  let get_proof t ~address:_ ~slots:_ ~block:_ = let%lwt () = check_closed t in Lwt.return ""
  let get_block_header t block_number =
    let%lwt () = check_closed t in
    Lwt.return { 
      Helios_consensus.number = block_number;
      hash = "0x0";
      parent_hash = "0x0";
      timestamp = 0L;
      state_root = "0x0";
      transactions_root = "0x0";
      receipts_root = "0x0";
    }
  let get_execution_payload t block_number =
    let%lwt () = check_closed t in
    Lwt.return {
      Helios_consensus.block_number;
      block_hash = "0x0";
      transactions = [];
      state_root = "0x0";
    }
end

module TestMultiClient = Helios_consensus.Multi_consensus_client.Make(MockClient)

let run_scenario name setup_fn =
  Printf.printf "\n=== Scenario: %s ===\n" name;
  
  let%lwt () = setup_fn () in
  
  Printf.printf "\n";
  Lwt.return_unit

let () =
  Lwt_main.run begin
    Printf.printf "\n";
    Printf.printf "╔════════════════════════════════════════════════════╗\n";
    Printf.printf "║  Consensus Scenarios Example                      ║\n";
    Printf.printf "╚════════════════════════════════════════════════════╝\n";
    
    (* Scenario 1: All nodes agree (100% consensus) *)
    let%lwt () = run_scenario "All 3 nodes agree (100% consensus)" (fun () ->
      let endpoints = [
        Helios_consensus.make_endpoint ~url:"http://node1" ~name:"node-1" ();
        Helios_consensus.make_endpoint ~url:"http://node2" ~name:"node-2" ();
        Helios_consensus.make_endpoint ~url:"http://node3" ~name:"node-3" ();
      ] in
      
      let%lwt client = TestMultiClient.create endpoints in
      let%lwt (result, stats) = TestMultiClient.block_number client in
      
      (match result with
      | Helios_consensus.Consensus block_num ->
          Printf.printf "✓ Consensus achieved!\n";
          Printf.printf "  Block number: %Ld\n" block_num;
          Printf.printf "  Agreement: %.0f%%\n" (stats.agreement_ratio *. 100.0);
          Printf.printf "  Responses: %d/%d successful\n" 
            stats.successful_responses stats.total_nodes;
      | _ -> Printf.printf "✗ Unexpected result\n");
      
      Lwt.return_unit
    ) in
    
    (* Scenario 2: 2/3 nodes agree (consensus achieved) *)
    let%lwt () = run_scenario "2 out of 3 nodes agree (67% consensus)" (fun () ->
      Printf.printf "Note: This scenario requires custom mock behavior\n";
      Printf.printf "In a real implementation:\n";
      Printf.printf "  - Node 1 returns: 18000000\n";
      Printf.printf "  - Node 2 returns: 18000000\n";
      Printf.printf "  - Node 3 returns: 18000001 (different)\n";
      Printf.printf "Result: ✓ Consensus on 18000000 (2/3 = 67%%)\n";
      Lwt.return_unit
    ) in
    
    (* Scenario 3: All nodes disagree (no consensus) *)
    let%lwt () = run_scenario "All 3 nodes disagree (no consensus)" (fun () ->
      Printf.printf "Note: This scenario requires custom mock behavior\n";
      Printf.printf "In a real implementation:\n";
      Printf.printf "  - Node 1 returns: 18000000\n";
      Printf.printf "  - Node 2 returns: 18000001\n";
      Printf.printf "  - Node 3 returns: 18000002\n";
      Printf.printf "Result: ✗ NoConsensus - no majority agreement\n";
      Lwt.return_unit
    ) in
    
    (* Scenario 4: Insufficient responses *)
    let%lwt () = run_scenario "Only 1 node responds (insufficient)" (fun () ->
      Printf.printf "Note: This scenario requires custom mock behavior\n";
      Printf.printf "In a real implementation:\n";
      Printf.printf "  - Node 1 returns: 18000000\n";
      Printf.printf "  - Node 2: timeout\n";
      Printf.printf "  - Node 3: error\n";
      Printf.printf "Result: ✗ InsufficientResponses(1) - need at least 2/3\n";
      Lwt.return_unit
    ) in
    
    Printf.printf "\n";
    Printf.printf "All scenarios completed!\n";
    Printf.printf "\nKey Takeaways:\n";
    Printf.printf "  • 2/3 majority required for consensus\n";
    Printf.printf "  • Handles node failures gracefully\n";
    Printf.printf "  • Provides detailed statistics\n";
    Printf.printf "  • Byzantine fault tolerant\n\n";
    
    Lwt.return_unit
  end

