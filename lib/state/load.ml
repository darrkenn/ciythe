open Core

let to_map (path : string) : string String.Map.t=
 (* Iter lines, and split on = *)
  List.fold 
  (In_channel.read_lines path) 
  ~init:String.Map.empty 
  ~f:(fun acc l -> 
    let (k, v) = match String.lsplit2 l ~on:'=' with | Some (k,v) -> (k,v) | None -> Printf.sprintf "invalid %s line: %s" path l |> Log.err ; exit 1; in 
    acc |> Map.set ~key:k ~data:v)

let parse_config : Types.config = 
  if Stdlib.Sys.file_exists "/var/cythe/controller/config" then
    let map = to_map "/var/cythe/controller/config" in
    let port  = try Map.find map "port"  |> Option.value ~default:"8091" |> Int.of_string  with Failure _ -> Log.warn "invalid port value"; 8091 in
    let await = try Map.find map "await" |> Option.value ~default:"true" |> Bool.of_string with Failure _ -> Log.warn "invalid await value"; true in
    {port = port; await = await}
  else {port = 8091; await = true}


let parse_repos : Types.repo list =
  let handle_repo (path : string) : Types.repo =
    let get_val (map : string String.Map.t) (key : string) : string =
      match Map.find map key with
      | Some v -> v 
      | None -> Printf.sprintf "missing name in %s" path |> Log.err; exit 1
    in

    let map = to_map path in
    let name   = get_val map "name"   in
    let org    = get_val map "org"    in
    let secret = get_val map "secret" in
    {name = name; org = org; secret = secret}
  in

  let folder = "/var/cythe/controller/repos" in
  if Stdlib.Sys.file_exists folder && Stdlib.Sys.is_directory folder then
    let files = Stdlib.Sys.readdir folder in
    if Array.length files = 0 then (Log.err "no repos"; exit 1;);
    Array.fold files ~init:[] ~f:(fun acc f -> List.append acc [Printf.sprintf "%s/%s" folder f |> handle_repo])
  else (Log.err "/var/cythe/controller/repos doesn't exist"; exit 1;)

let load = 
  let config = parse_config in
  let repos = parse_repos in
  List.iter repos ~f:(fun r -> Printf.printf "name = %s, org = %s, secret = %s\n" r.name r.org r.secret);
  Log.info (Printf.sprintf "port = %d, await = %b" config.port config.await)
  (* let config = parse_config in *)
