(** Consensus logic for aggregating multiple client responses *)

open Types

(** Compare two values for equality *)
let equal_with (eq : 'a -> 'a -> bool) (x : 'a) (y : 'a) : bool = eq x y

(** Count occurrences of each unique value in a list *)
let count_occurrences (eq : 'a -> 'a -> bool) (xs : 'a list) : ('a * int) list =
  let rec count acc = function
    | [] -> acc
    | x :: xs ->
        let existing = List.find_opt (fun (y, _) -> eq x y) acc in
        match existing with
        | Some (_, n) ->
            let acc' = List.filter (fun (y, _) -> not (eq x y)) acc in
            count ((x, n + 1) :: acc') xs
        | None ->
            count ((x, 1) :: acc) xs
  in
  count [] xs

(** Find the value with the most occurrences *)
let find_majority (eq : 'a -> 'a -> bool) (xs : 'a list) : ('a * int) option =
  match count_occurrences eq xs with
  | [] -> None
  | counts ->
      let sorted = List.sort (fun (_, n1) (_, n2) -> compare n2 n1) counts in
      Some (List.hd sorted)

(** Check if a value has 2/3 majority *)
let has_two_thirds_majority (total : int) (count : int) : bool =
  float_of_int count >= (float_of_int total *. 2.0 /. 3.0)

(** Extract successful responses from client responses *)
let extract_successes (responses : 'a client_response list) : 'a list =
  List.filter_map (function
    | Success x -> Some x
    | _ -> None
  ) responses

(** Count response types *)
let count_responses (responses : 'a client_response list) : int * int * int =
  List.fold_left (fun (succ, fail, timeout) resp ->
    match resp with
    | Success _ -> (succ + 1, fail, timeout)
    | Failure _ -> (succ, fail + 1, timeout)
    | Timeout -> (succ, fail, timeout + 1)
  ) (0, 0, 0) responses

(** Calculate consensus statistics *)
let calculate_stats 
    (total : int) 
    (responses : 'a client_response list) 
    (consensus_achieved : bool)
    (agreement_count : int) : consensus_stats =
  let (successful, failed, timeouts) = count_responses responses in
  {
    total_nodes = total;
    successful_responses = successful;
    failed_responses = failed;
    timeout_responses = timeouts;
    consensus_achieved;
    agreement_ratio = 
      if successful > 0 
      then float_of_int agreement_count /. float_of_int successful
      else 0.0;
  }

(** 
  Reach consensus from multiple client responses.
  Requires 2/3 majority agreement among successful responses.
*)
let reach_consensus 
    (eq : 'a -> 'a -> bool) 
    (responses : 'a client_response list) : 'a consensus_result * consensus_stats =
  let total = List.length responses in
  let successes = extract_successes responses in
  let num_successes = List.length successes in
  
  (* Need at least 2/3 of total nodes to respond successfully *)
  if not (has_two_thirds_majority total num_successes) then
    let stats = calculate_stats total responses false 0 in
    (InsufficientResponses num_successes, stats)
  else
    match find_majority eq successes with
    | None ->
        let stats = calculate_stats total responses false 0 in
        (NoConsensus "No responses to compare", stats)
    | Some (value, count) ->
        if has_two_thirds_majority num_successes count then
          let stats = calculate_stats total responses true count in
          (Consensus value, stats)
        else
          let stats = calculate_stats total responses false count in
          (NoConsensus 
            (Printf.sprintf "Majority found (%d/%d) but not 2/3" count num_successes),
           stats)

(** Equality functions for common types *)
module Equality = struct
  let block_header (h1 : block_header) (h2 : block_header) : bool =
    h1.hash = h2.hash && 
    h1.number = h2.number &&
    h1.state_root = h2.state_root
  
  let execution_payload (p1 : execution_payload) (p2 : execution_payload) : bool =
    p1.block_hash = p2.block_hash &&
    p1.block_number = p2.block_number &&
    p1.state_root = p2.state_root
  
  let string (s1 : string) (s2 : string) : bool = s1 = s2
  
  let int64 (i1 : int64) (i2 : int64) : bool = i1 = i2
end

