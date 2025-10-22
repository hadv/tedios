(** Tests for the consensus algorithm *)

open Helios_consensus

(** Test: All nodes agree (100% consensus) *)
let test_all_agree () =
  Printf.printf "Test: All 3 nodes agree (100%% consensus)...\n";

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

(** Test: 2/3 nodes agree (67% consensus) *)
let test_two_thirds_agree () =
  Printf.printf "Test: 2 out of 3 nodes agree (67%% consensus)...\n";

  let responses = [
    Types.Success 18000000L;
    Types.Success 18000000L;
    Types.Success 18000001L;  (* Different value *)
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

(** Test: All nodes disagree (no consensus) *)
let test_all_disagree () =
  Printf.printf "Test: All 3 nodes disagree (no consensus)...\n";

  let responses = [
    Types.Success 18000000L;
    Types.Success 18000001L;
    Types.Success 18000002L;
  ] in

  let (result, _stats) = Consensus.reach_consensus Consensus.Equality.int64 responses in

  match result with
  | NoConsensus _ ->
      Printf.printf "  ✓ No consensus (as expected)\n";
      true
  | _ ->
      Printf.printf "  ✗ Expected no consensus\n";
      false

(** Test: Insufficient responses (only 1 node) *)
let test_insufficient_responses () =
  Printf.printf "Test: Only 1 node responds (insufficient)...\n";

  let responses = [
    Types.Success 18000000L;
    Types.Failure "timeout";
    Types.Failure "connection refused";
  ] in

  let (result, _stats) = Consensus.reach_consensus Consensus.Equality.int64 responses in

  match result with
  | InsufficientResponses n ->
      assert (n = 1);
      Printf.printf "  ✓ Insufficient responses: %d\n" n;
      true
  | _ ->
      Printf.printf "  ✗ Expected insufficient responses\n";
      false

(** Test: Exactly 2/3 threshold (minimum for consensus) *)
let test_exact_threshold () =
  Printf.printf "Test: Exactly 2/3 threshold with 3 nodes...\n";

  let responses = [
    Types.Success 18000000L;
    Types.Success 18000000L;
    Types.Timeout;
  ] in

  let (result, _stats) = Consensus.reach_consensus Consensus.Equality.int64 responses in

  match result with
  | Consensus value ->
      assert (value = 18000000L);
      Printf.printf "  ✓ Consensus achieved at threshold: %Ld\n" value;
      true
  | _ ->
      Printf.printf "  ✗ Expected consensus at threshold\n";
      false

(** Test: 5 nodes with 4 agreeing (80% consensus) *)
let test_five_nodes () =
  Printf.printf "Test: 5 nodes with 4 agreeing (80%% consensus)...\n";

  let responses = [
    Types.Success 18000000L;
    Types.Success 18000000L;
    Types.Success 18000000L;
    Types.Success 18000000L;
    Types.Success 18000001L;  (* Different *)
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

(** Test: All nodes fail *)
let test_all_fail () =
  Printf.printf "Test: All nodes fail...\n";

  let responses = [
    Types.Timeout;
    Types.Failure "connection refused";
    Types.Failure "network error";
  ] in

  let (result, _stats) = Consensus.reach_consensus Consensus.Equality.int64 responses in

  match result with
  | InsufficientResponses n ->
      assert (n = 0);
      Printf.printf "  ✓ All nodes failed: %d responses\n" n;
      true
  | _ ->
      Printf.printf "  ✗ Expected insufficient responses\n";
      false

(** Run all tests *)
let () =
  Printf.printf "\n";
  Printf.printf "╔════════════════════════════════════════════════════╗\n";
  Printf.printf "║  Consensus Algorithm Tests                        ║\n";
  Printf.printf "╚════════════════════════════════════════════════════╝\n";
  Printf.printf "\n";
  
  let tests = [
    ("All nodes agree", test_all_agree);
    ("2/3 nodes agree", test_two_thirds_agree);
    ("All nodes disagree", test_all_disagree);
    ("Insufficient responses", test_insufficient_responses);
    ("Exact 2/3 threshold", test_exact_threshold);
    ("5 nodes scenario", test_five_nodes);
    ("All nodes fail", test_all_fail);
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

