(** Helios process manager - Launch and manage Helios client processes from OCaml *)

open Lwt.Infix
open Types

(** Configuration for a Helios process *)
type helios_config = {
  consensus_rpc: string;        (** Consensus RPC endpoint (e.g., beacon chain) *)
  execution_rpc: string;        (** Execution RPC endpoint (e.g., Geth, Erigon) *)
  rpc_port: int;                (** Port for Helios RPC server *)
  checkpoint: string option;    (** Optional checkpoint for faster sync *)
  network: string;              (** Network: mainnet, goerli, sepolia *)
  data_dir: string option;      (** Optional data directory *)
  log_level: string;            (** Log level: info, debug, trace *)
}

(** Helios process handle *)
type helios_process = {
  config: helios_config;
  process: Lwt_process.process_full;
  mutable running: bool;
  endpoint: endpoint;
}

(** Create default Helios configuration *)
let make_config 
    ~consensus_rpc 
    ~execution_rpc 
    ~rpc_port 
    ?(checkpoint=None)
    ?(network="mainnet")
    ?(data_dir=None)
    ?(log_level="info")
    () =
  {
    consensus_rpc;
    execution_rpc;
    rpc_port;
    checkpoint;
    network;
    data_dir;
    log_level;
  }

(** Build Helios command line arguments *)
let build_helios_args config =
  let base_args = [
    "helios";
    "--consensus-rpc"; config.consensus_rpc;
    "--execution-rpc"; config.execution_rpc;
    "--rpc-port"; string_of_int config.rpc_port;
    "--network"; config.network;
    "--log-level"; config.log_level;
  ] in
  
  let with_checkpoint = match config.checkpoint with
    | Some cp -> base_args @ ["--checkpoint"; cp]
    | None -> base_args
  in
  
  let with_data_dir = match config.data_dir with
    | Some dir -> with_checkpoint @ ["--data-dir"; dir]
    | None -> with_checkpoint
  in
  
  with_data_dir

(** Start a Helios process *)
let start_helios config =
  let args = build_helios_args config in
  let cmd = String.concat " " args in
  
  Printf.printf "Starting Helios: %s\n" cmd;
  
  (* Launch Helios process *)
  let process = Lwt_process.open_process_full ("helios", Array.of_list (List.tl args)) in
  
  (* Wait a bit for Helios to start *)
  let%lwt () = Lwt_unix.sleep 2.0 in
  
  (* Create endpoint for this Helios instance *)
  let endpoint = {
    url = Printf.sprintf "http://localhost:%d" config.rpc_port;
    name = Printf.sprintf "helios-%d" config.rpc_port;
    timeout = 30.0;
  } in
  
  let handle = {
    config;
    process;
    running = true;
    endpoint;
  } in
  
  Printf.printf "✓ Helios started on port %d\n" config.rpc_port;
  Lwt.return handle

(** Stop a Helios process *)
let stop_helios handle =
  if handle.running then begin
    Printf.printf "Stopping Helios on port %d...\n" handle.config.rpc_port;
    handle.running <- false;
    handle.process#terminate;
    let%lwt status = handle.process#status in
    match status with
    | Lwt_unix.WEXITED code ->
        Printf.printf "✓ Helios stopped (exit code: %d)\n" code;
        Lwt.return_unit
    | Lwt_unix.WSIGNALED signal ->
        Printf.printf "✓ Helios stopped (signal: %d)\n" signal;
        Lwt.return_unit
    | Lwt_unix.WSTOPPED signal ->
        Printf.printf "✓ Helios stopped (stopped: %d)\n" signal;
        Lwt.return_unit
  end else
    Lwt.return_unit

(** Check if Helios process is still running *)
let is_running handle =
  handle.running && handle.process#state = Lwt_process.Running

(** Get endpoint for a Helios process *)
let get_endpoint handle =
  handle.endpoint

(** Read stdout from Helios process *)
let read_stdout handle =
  let%lwt line = Lwt_io.read_line_opt handle.process#stdout in
  Lwt.return line

(** Read stderr from Helios process *)
let read_stderr handle =
  let%lwt line = Lwt_io.read_line_opt handle.process#stderr in
  Lwt.return line

(** Monitor Helios process logs *)
let monitor_logs handle callback =
  let rec read_loop () =
    if is_running handle then
      let%lwt line_opt = read_stdout handle in
      match line_opt with
      | Some line ->
          callback line;
          read_loop ()
      | None ->
          Lwt_unix.sleep 0.1 >>= read_loop
    else
      Lwt.return_unit
  in
  read_loop ()

(** Wait for Helios to be ready (synced) *)
let wait_for_ready handle ?(timeout=60.0) () =
  let start_time = Unix.gettimeofday () in
  
  let rec check_ready () =
    let elapsed = Unix.gettimeofday () -. start_time in
    if elapsed > timeout then
      Lwt.return_error "Timeout waiting for Helios to be ready"
    else if not (is_running handle) then
      Lwt.return_error "Helios process died"
    else
      (* TODO: Make actual RPC call to check sync status *)
      (* For now, just wait a bit *)
      let%lwt () = Lwt_unix.sleep 1.0 in
      if elapsed > 5.0 then
        Lwt.return_ok ()
      else
        check_ready ()
  in
  
  check_ready ()

(** Restart a Helios process *)
let restart_helios handle =
  let%lwt () = stop_helios handle in
  let%lwt () = Lwt_unix.sleep 1.0 in
  start_helios handle.config

(** Health check for Helios process *)
let health_check handle =
  if not (is_running handle) then
    Lwt.return_error "Process not running"
  else
    (* TODO: Make actual RPC call to verify health *)
    Lwt.return_ok ()

(** Helios cluster manager *)
module ClusterManager = struct
  type t = {
    processes: helios_process list ref;
    mutable auto_restart: bool;
  }
  
  let create ?(auto_restart=true) () =
    { processes = ref []; auto_restart }
  
  let add_helios cluster config =
    let%lwt handle = start_helios config in
    cluster.processes := handle :: !(cluster.processes);
    Lwt.return handle
  
  let remove_helios cluster handle =
    let%lwt () = stop_helios handle in
    cluster.processes := List.filter (fun h -> h != handle) !(cluster.processes);
    Lwt.return_unit
  
  let get_all_endpoints cluster =
    List.map get_endpoint !(cluster.processes)
  
  let get_running_endpoints cluster =
    !(cluster.processes)
    |> List.filter is_running
    |> List.map get_endpoint
  
  let stop_all cluster =
    Lwt_list.iter_p stop_helios !(cluster.processes)
  
  let health_check_all cluster =
    let%lwt results = Lwt_list.map_p (fun h ->
      let%lwt result = health_check h in
      Lwt.return (h, result)
    ) !(cluster.processes) in
    Lwt.return results
  
  let monitor_cluster cluster =
    let rec monitor_loop () =
      let%lwt () = Lwt_unix.sleep 10.0 in
      
      (* Check health of all processes *)
      let%lwt health_results = health_check_all cluster in
      
      (* Restart failed processes if auto_restart is enabled *)
      let%lwt () = 
        if cluster.auto_restart then
          Lwt_list.iter_p (fun (handle, result) ->
            match result with
            | Error msg ->
                Printf.printf "⚠ Helios on port %d unhealthy: %s\n" 
                  handle.config.rpc_port msg;
                Printf.printf "↻ Restarting...\n";
                let%lwt new_handle = restart_helios handle in
                (* Update reference *)
                cluster.processes := 
                  List.map (fun h -> if h == handle then new_handle else h) 
                    !(cluster.processes);
                Lwt.return_unit
            | Ok () ->
                Lwt.return_unit
          ) health_results
        else
          Lwt.return_unit
      in
      
      monitor_loop ()
    in
    monitor_loop ()
  
  let get_stats cluster =
    let total = List.length !(cluster.processes) in
    let running = List.length (List.filter is_running !(cluster.processes)) in
    Printf.printf "Cluster stats: %d/%d processes running\n" running total;
    (running, total)
end

