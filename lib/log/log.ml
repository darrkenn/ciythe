let err (async : bool) (msg : string) =
  if async then ignore(msg |> Lwt_io.printf "[\027[1;91merror\027[0m] cythe: %s\n")
  else msg |> Printf.printf "[\027[1;91merror\027[0m] cythe: %s\n"

let info (async : bool) (msg : string) =
  if async then ignore(msg |> Lwt_io.printf "[\027[1;92minfo\027[0m] cythe: %s\n")
  else msg |> Printf.printf "[\027[1;92minfo\027[0m] cythe: %s\n"

let warn (async : bool) (msg : string) =
  if async then ignore(msg |> Lwt_io.printf "[\027[1;93mwarn\027[0m] cythe: %s\n")
  else msg |> Printf.printf "[\027[1;93mwarn\027[0m] cythe: %s\n"
