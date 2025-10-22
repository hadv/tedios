(** Main entry point for the multi-consensus HTTP JSON-RPC server *)

let () =
  Lwt_main.run begin
    Printf.printf "\n";
    Printf.printf "╔════════════════════════════════════════════════════╗\n";
    Printf.printf "║  Helios Multi-Consensus JSON-RPC Server           ║\n";
    Printf.printf "╚════════════════════════════════════════════════════╝\n";
    Printf.printf "\n";

    (* Configure endpoints for the 3 Helios nodes *)
    Printf.printf "Configuring consensus endpoints...\n";
    let endpoints = [
      Helios_consensus.make_endpoint
        ~url:"http://localhost:8546"
        ~name:"helios-node-1"
        ~timeout:10.0 ();

      Helios_consensus.make_endpoint
        ~url:"http://localhost:8547"
        ~name:"helios-node-2"
        ~timeout:10.0 ();

      Helios_consensus.make_endpoint
        ~url:"http://localhost:8548"
        ~name:"helios-node-3"
        ~timeout:10.0 ();
    ] in

    Printf.printf "✓ Configured %d consensus endpoints\n\n" (List.length endpoints);

    (* Create multi-consensus client *)
    Printf.printf "Creating multi-consensus client...\n";
    let%lwt client = Helios_consensus.create endpoints in
    Printf.printf "✓ Multi-consensus client created\n\n";

    (* Start HTTP JSON-RPC server *)
    Printf.printf "Starting HTTP JSON-RPC server on port 8545...\n";
    Printf.printf "Clients can connect to: http://localhost:8545\n\n";
    Printf.printf "Press Ctrl+C to stop the server\n";
    Printf.printf "════════════════════════════════════════════════════\n\n";

    (* TODO: Implement actual HTTP server here *)
    (* For now, just demonstrate the client works *)
    Printf.printf "Testing consensus client...\n";
    let%lwt (result, stats) = Helios_consensus.block_number client in

    (match result with
    | Helios_consensus.Consensus block_num ->
        Printf.printf "✓ Block number: %Ld\n" block_num;
        Printf.printf "  Consensus: %.0f%% (%d/%d nodes)\n"
          (stats.agreement_ratio *. 100.0)
          stats.successful_responses
          stats.total_nodes;
    | Helios_consensus.NoConsensus msg ->
        Printf.printf "✗ No consensus: %s\n" msg;
    | Helios_consensus.InsufficientResponses n ->
        Printf.printf "✗ Insufficient responses: %d\n" n);

    Printf.printf "\n";
    Printf.printf "Server ready! (HTTP server implementation pending)\n";
    Printf.printf "Note: Full HTTP server requires additional dependencies (cohttp-lwt-unix)\n\n";

    (* Keep server running *)
    let%lwt () = Lwt_unix.sleep 1.0 in

    (* Cleanup *)
    let%lwt () = Helios_consensus.Client.close client in
    Printf.printf "Server stopped.\n";

    Lwt.return_unit
  end

