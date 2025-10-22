(** Tests for the multi-consensus client *)

open Helios_consensus

(** Mock client for testing *)
module MockClient : Helios_client.CLIENT = struct
  [@@@warning "-32"]  (* Suppress unused value warnings *)
  
  type t = {
    _endpoint: endpoint;
    mutable closed: bool;
  }

  let create endpoint = {
    _endpoint = endpoint;
    closed = false;
  }
  
  let close t = t.closed <- true; Lwt.return_unit
  
  let check_closed t =
    if t.closed then Lwt.fail_with "Client is closed" else Lwt.return_unit
  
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
      number = 0L;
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
      number = 0L;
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
      number = block_number;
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
      block_number;
      block_hash = "0x0";
      transactions = [];
      state_root = "0x0";
    }
end

module TestMultiClient = Multi_consensus_client.Make(MockClient)

(** Test: All nodes agree *)
let test_all_agree () =
  Lwt_main.run begin
    Printf.printf "Test: All 3 nodes agree...\n";
    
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
        assert (stats.agreement_ratio = 1.0);
        Printf.printf "  ✓ Consensus: %Ld (%.0f%%)\n" value (stats.agreement_ratio *. 100.0);
        Lwt.return true
    | _ ->
        Printf.printf "  ✗ Expected consensus\n";
        Lwt.return false
  end

(** Test: Get balance *)
let test_get_balance () =
  Lwt_main.run begin
    Printf.printf "Test: Get balance with consensus...\n";
    
    let endpoints = [
      make_endpoint ~url:"http://node1" ~name:"node-1" ();
      make_endpoint ~url:"http://node2" ~name:"node-2" ();
      make_endpoint ~url:"http://node3" ~name:"node-3" ();
    ] in
    
    let%lwt client = TestMultiClient.create endpoints in
    let%lwt (result, stats) = TestMultiClient.get_balance client 
      ~address:"0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb"
      ~block:Helios_client.Latest in
    let%lwt () = TestMultiClient.close client in
    
    match result with
    | Consensus value ->
        assert (value = 1000000000000000000L);
        assert (stats.consensus_achieved);
        Printf.printf "  ✓ Balance: %Ld wei (%.0f%% consensus)\n" 
          value (stats.agreement_ratio *. 100.0);
        Lwt.return true
    | _ ->
        Printf.printf "  ✗ Expected consensus\n";
        Lwt.return false
  end

(** Test: Client lifecycle *)
let test_client_lifecycle () =
  Lwt_main.run begin
    Printf.printf "Test: Client lifecycle (create/close)...\n";
    
    let endpoints = [
      make_endpoint ~url:"http://node1" ~name:"node-1" ();
      make_endpoint ~url:"http://node2" ~name:"node-2" ();
      make_endpoint ~url:"http://node3" ~name:"node-3" ();
    ] in
    
    let%lwt client = TestMultiClient.create endpoints in
    let%lwt () = TestMultiClient.close client in
    
    Printf.printf "  ✓ Client created and closed successfully\n";
    Lwt.return true
  end

(** Run all tests *)
let () =
  Printf.printf "\n";
  Printf.printf "╔════════════════════════════════════════════════════╗\n";
  Printf.printf "║  Multi-Consensus Client Tests                     ║\n";
  Printf.printf "╚════════════════════════════════════════════════════╝\n";
  Printf.printf "\n";
  
  let tests = [
    ("All nodes agree", test_all_agree);
    ("Get balance", test_get_balance);
    ("Client lifecycle", test_client_lifecycle);
  ] in
  
  let results = List.map (fun (name, test) ->
    Printf.printf "\n";
    let result = test () in
    (name, result)
  ) tests in
  
  Printf.printf "\n";
  Printf.printf "════════════════════════════════════════════════════\n";
  Printf.printf "Test Results:\n";
  Printf.printf "════════════════════════════════════════════════════\n";
  
  let passed = List.filter snd results |> List.length in
  let total = List.length results in
  
  List.iter (fun (name, result) ->
    let status = if result then "✓ PASS" else "✗ FAIL" in
    Printf.printf "  %s: %s\n" status name;
  ) results;
  
  Printf.printf "\n";
  Printf.printf "Passed: %d/%d tests\n" passed total;
  Printf.printf "\n";
  
  if passed = total then begin
    Printf.printf "✅ All tests passed!\n\n";
    exit 0
  end else begin
    Printf.printf "❌ Some tests failed!\n\n";
    exit 1
  end

