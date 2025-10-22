(**
 * Simple Example: Basic Multi-Consensus Usage
 *
 * This example shows the simplest way to use the Helios multi-consensus client.
 *)

let () =
  Lwt_main.run begin
    Printf.printf "\n";
    Printf.printf "╔════════════════════════════════════════════════════╗\n";
    Printf.printf "║  Simple Multi-Consensus Example                   ║\n";
    Printf.printf "╚════════════════════════════════════════════════════╝\n";
    Printf.printf "\n";
    
    (* Step 1: Create endpoints *)
    Printf.printf "Step 1: Creating endpoints...\n";
    let endpoints = [
      Helios_consensus.make_endpoint 
        ~url:"http://localhost:8546" 
        ~name:"helios-1" 
        ~timeout:10.0 ();
      
      Helios_consensus.make_endpoint 
        ~url:"http://localhost:8547" 
        ~name:"helios-2" 
        ~timeout:10.0 ();
      
      Helios_consensus.make_endpoint 
        ~url:"http://localhost:8548" 
        ~name:"helios-3" 
        ~timeout:10.0 ();
    ] in
    Printf.printf "✓ Created %d endpoints\n\n" (List.length endpoints);
    
    (* Step 2: Create multi-consensus client *)
    Printf.printf "Step 2: Creating multi-consensus client...\n";
    let%lwt client = Helios_consensus.create endpoints in
    Printf.printf "✓ Client created\n\n";
    
    (* Step 3: Query block number with consensus *)
    Printf.printf "Step 3: Querying block number with 2/3 consensus...\n";
    let%lwt (result, stats) = Helios_consensus.block_number client in
    
    (match result with
    | Helios_consensus.Consensus block_num ->
        Printf.printf "✓ Block number: %Ld\n" block_num;
        Printf.printf "  Consensus achieved: %.0f%% agreement\n" 
          (stats.agreement_ratio *. 100.0);
        Printf.printf "  Successful responses: %d/%d\n" 
          stats.successful_responses stats.total_nodes;
    | Helios_consensus.NoConsensus msg ->
        Printf.printf "✗ No consensus: %s\n" msg;
    | Helios_consensus.InsufficientResponses n ->
        Printf.printf "✗ Insufficient responses: only %d nodes responded\n" n);
    
    Printf.printf "\n";
    
    (* Step 4: Query balance with consensus *)
    Printf.printf "Step 4: Querying balance with 2/3 consensus...\n";
    let address = "0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb" in
    let%lwt (result, stats) = Helios_consensus.get_balance client 
      ~address 
      ~block:Helios_consensus.Helios_client.Latest in
    
    (match result with
    | Helios_consensus.Consensus balance ->
        Printf.printf "✓ Balance: %Ld wei\n" balance;
        Printf.printf "  Consensus: %.0f%%\n" (stats.agreement_ratio *. 100.0);
    | Helios_consensus.NoConsensus msg ->
        Printf.printf "✗ No consensus: %s\n" msg;
    | Helios_consensus.InsufficientResponses n ->
        Printf.printf "✗ Only %d responses\n" n);
    
    Printf.printf "\n";
    
    (* Step 5: Close client *)
    Printf.printf "Step 5: Closing client...\n";
    let%lwt () = Helios_consensus.Client.close client in
    Printf.printf "✓ Client closed\n\n";
    
    Printf.printf "Example completed successfully!\n\n";
    
    Lwt.return_unit
  end

