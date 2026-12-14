let err (msg : string) =
  Printf.printf "[\027[1;91merror\027[0m] cythe: %s\n" msg

let info (msg : string) =
  Printf.printf "[\027[1;92minfo\027[0m] cythe: %s\n" msg

let warn (msg : string) =
  Printf.printf "[\027[1;93mwarn\027[0m] cythe: %s\n" msg
