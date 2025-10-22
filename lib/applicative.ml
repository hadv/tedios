(** Applicative functor interface and implementations for consensus *)

(** Applicative functor signature *)
module type APPLICATIVE = sig
  type 'a t
  
  val pure : 'a -> 'a t
  val apply : ('a -> 'b) t -> 'a t -> 'b t
  val map : ('a -> 'b) -> 'a t -> 'b t
  val map2 : ('a -> 'b -> 'c) -> 'a t -> 'b t -> 'c t
  val map3 : ('a -> 'b -> 'c -> 'd) -> 'a t -> 'b t -> 'c t -> 'd t
end

(** Lwt-based applicative functor *)
module LwtApplicative : APPLICATIVE with type 'a t = 'a Lwt.t = struct
  type 'a t = 'a Lwt.t
  
  let pure = Lwt.return
  
  let apply f x =
    let%lwt f' = f in
    let%lwt x' = x in
    Lwt.return (f' x')
  
  let map f x = Lwt.map f x
  
  let map2 f x y =
    let%lwt x' = x in
    let%lwt y' = y in
    Lwt.return (f x' y')
  
  let map3 f x y z =
    let%lwt x' = x in
    let%lwt y' = y in
    let%lwt z' = z in
    Lwt.return (f x' y' z')
end

(** Parallel applicative - executes all operations concurrently *)
module ParallelApplicative : APPLICATIVE with type 'a t = 'a Lwt.t = struct
  type 'a t = 'a Lwt.t
  
  let pure = Lwt.return
  
  let apply f x =
    let%lwt f', x' = Lwt.both f x in
    Lwt.return (f' x')
  
  let map f x = Lwt.map f x
  
  let map2 f x y =
    let%lwt x', y' = Lwt.both x y in
    Lwt.return (f x' y')
  
  let map3 f x y z =
    let%lwt (x', (y', z')) = Lwt.both x (Lwt.both y z) in
    Lwt.return (f x' y' z')
end

(** Applicative operators *)
module Infix (A : APPLICATIVE) = struct
  let (<*>) = A.apply
  let (<$>) = A.map
  let (let+) x f = A.map f x
  let (and+) x y = A.map2 (fun a b -> (a, b)) x y
end

(** List traversal using applicative *)
module Traverse (A : APPLICATIVE) = struct
  let rec traverse (f : 'a -> 'b A.t) (xs : 'a list) : 'b list A.t =
    match xs with
    | [] -> A.pure []
    | x :: xs' ->
        A.map2 (fun y ys -> y :: ys) (f x) (traverse f xs')
  
  let sequence (xs : 'a A.t list) : 'a list A.t =
    traverse (fun x -> x) xs
end

(** Parallel list traversal *)
module ParallelTraverse = struct
  let traverse (f : 'a -> 'b Lwt.t) (xs : 'a list) : 'b list Lwt.t =
    Lwt_list.map_p f xs
  
  let sequence (xs : 'a Lwt.t list) : 'a list Lwt.t =
    Lwt.all xs
end

