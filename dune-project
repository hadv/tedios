(lang dune 3.7)
(name helios_consensus)
(version 0.1.0)

(generate_opam_files true)

(source (github hadv/tedios))
(authors "Ha DANG")
(maintainers "dvietha@gmail.com")

(package
 (name helios_consensus)
 (synopsis "Multi-consensus wrapper for Helios light client")
 (description "A secure wrapper that supports multiple consensus RPC endpoints with 2/3 majority validation")
 (depends
  (ocaml (>= 4.14))
  (dune (>= 3.7))
  (lwt (>= 5.6.0))
  (lwt_ppx (>= 2.1.0))
  (cohttp-lwt-unix (>= 5.0.0))
  (yojson (>= 2.0.0))
  (ppx_deriving (>= 5.2))
  (ppx_deriving_yojson (>= 3.7.0))
  (logs (>= 0.7.0))
  (fmt (>= 0.9.0))))

