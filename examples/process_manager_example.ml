(**
 * Process Manager Example: Managing Helios Processes from OCaml
 *
 * This example shows how to launch and manage Helios client processes
 * directly from OCaml code.
 *)

let () =
  Lwt_main.run begin
    Printf.printf "\n";
    Printf.printf "╔════════════════════════════════════════════════════╗\n";
    Printf.printf "║  Helios Process Manager Example                   ║\n";
    Printf.printf "╚════════════════════════════════════════════════════╝\n";
    Printf.printf "\n";
    
    (* Step 1: Create cluster manager *)
    Printf.printf "Step 1: Creating cluster manager...\n";
    let _cluster = Helios_consensus.Helios_process_manager.ClusterManager.create
      ~auto_restart:true () in
    Printf.printf "✓ Cluster manager created (auto-restart enabled)\n\n";
    
    (* Step 2: Configure Helios instances *)
    Printf.printf "Step 2: Configuring Helios instances...\n";
    let configs = [
      Helios_consensus.Helios_process_manager.make_config
        ~consensus_rpc:"https://ethereum-beacon-api.publicnode.com"
        ~execution_rpc:"https://eth-mainnet.g.alchemy.com/v2/YOUR_KEY_1"
        ~rpc_port:8546
        ~network:"mainnet"
        ~log_level:"info"
        ();
      
      Helios_consensus.Helios_process_manager.make_config
        ~consensus_rpc:"https://beacon-nd-123-456-789.p2pify.com/YOUR_KEY"
        ~execution_rpc:"https://eth-mainnet.g.alchemy.com/v2/YOUR_KEY_2"
        ~rpc_port:8547
        ~network:"mainnet"
        ~log_level:"info"
        ();
      
      Helios_consensus.Helios_process_manager.make_config
        ~consensus_rpc:"https://lodestar-mainnet.chainsafe.io"
        ~execution_rpc:"https://mainnet.infura.io/v3/YOUR_KEY_3"
        ~rpc_port:8548
        ~network:"mainnet"
        ~log_level:"info"
        ();
    ] in
    Printf.printf "✓ Configured %d Helios instances\n\n" (List.length configs);
    
    (* Step 3: Start all Helios instances *)
    Printf.printf "Step 3: Starting Helios instances...\n";
    Printf.printf "(This will launch actual Helios processes)\n\n";
    
    (* Note: This will fail if Helios is not installed *)
    (* For demonstration, we'll show what would happen *)
    Printf.printf "Would start:\n";
    List.iteri (fun i _config ->
      Printf.printf "  %d. Helios instance configured\n" (i+1);
    ) configs;
    Printf.printf "\n";
    
    (* Uncomment to actually start (requires Helios installed):
    let%lwt handles = Lwt_list.map_p 
      (Helios_consensus.Helios_process_manager.ClusterManager.add_helios cluster) 
      configs in
    Printf.printf "✓ All Helios instances started\n\n";
    
    (* Step 4: Get endpoints from running instances *)
    Printf.printf "Step 4: Getting endpoints from running instances...\n";
    let endpoints = Helios_consensus.Helios_process_manager.ClusterManager.get_running_endpoints cluster in
    Printf.printf "✓ %d endpoints available\n\n" (List.length endpoints);
    
    (* Step 5: Create multi-consensus client *)
    Printf.printf "Step 5: Creating multi-consensus client...\n";
    let%lwt client = Helios_consensus.create endpoints in
    Printf.printf "✓ Client created\n\n";
    
    (* Step 6: Query with consensus *)
    Printf.printf "Step 6: Querying block number with consensus...\n";
    let%lwt (result, stats) = Helios_consensus.block_number client in
    
    (match result with
    | Helios_consensus.Consensus block_num ->
        Printf.printf "✓ Block number: %Ld (%.0f%% consensus)\n" 
          block_num (stats.agreement_ratio *. 100.0);
    | _ -> Printf.printf "✗ No consensus\n");
    
    Printf.printf "\n";
    
    (* Step 7: Monitor cluster health *)
    Printf.printf "Step 7: Checking cluster health...\n";
    let (running, total) = Helios_consensus.Helios_process_manager.ClusterManager.get_stats cluster in
    Printf.printf "✓ Cluster: %d/%d instances running\n\n" running total;
    
    (* Step 8: Cleanup *)
    Printf.printf "Step 8: Stopping all Helios instances...\n";
    let%lwt () = Helios_consensus.Helios_process_manager.ClusterManager.stop_all cluster in
    Printf.printf "✓ All instances stopped\n\n";
    *)
    
    Printf.printf "Example completed!\n";
    Printf.printf "\nNote: To actually run Helios processes, you need:\n";
    Printf.printf "  1. Install Helios: https://github.com/a16z/helios\n";
    Printf.printf "  2. Uncomment the code above\n";
    Printf.printf "  3. Replace YOUR_KEY_* with real API keys\n\n";
    
    Lwt.return_unit
  end

