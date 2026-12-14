open Core

let to_map (path : string) : string String.Map.t=
 (* Iter lines, and split on = *)
  List.fold 
  (In_channel.read_lines path) 
  ~init:String.Map.empty 
  ~f:(fun acc l -> 
    let (k, v) = match String.lsplit2 l ~on:'=' with | Some (k,v) -> (k,v) | None -> Printf.sprintf "invalid %s line: %s" path l |> Log.err ; exit 1; in 
    acc |> Map.set ~key:k ~data:v)


let get_val (map : string String.Map.t) (key : string) (path : string) : string =
  match Map.find map key with
  | Some v -> v 
  | None -> Printf.sprintf "missing name in %s" path |> Log.err; exit 1

let len_validate (key : string) (path : string) (v : string) : string =
  if String.length v = 0 then (Printf.sprintf "invalid key %s in %s" key path |> Log.err; exit 1); v



let parse_config : Types.config = 
  let file = "/var/cythe/controller/config" in
  if Stdlib.Sys.file_exists file then
    let map = to_map file in
    let port  = try Map.find map "port"  |> Option.value ~default:"8091" |> Int.of_string  with Failure _ -> Log.warn "invalid port value"; 8091 in
    let await = try Map.find map "await" |> Option.value ~default:"true" |> Bool.of_string with Failure _ -> Log.warn "invalid await value"; true in
    {port = port; await = await}
  else {port = 8091; await = true}


let parse_repos : Types.repo list =
  let handle_repo (path : string) : Types.repo =
    let map = to_map path in
    let name   = get_val map "name"   path |> len_validate "name"   path in
    let org    = get_val map "org"    path |> len_validate "org"    path in
    let secret = get_val map "secret" path |> len_validate "secret" path in
    {name = name; org = org; secret = secret}
  in

  let folder = "/var/cythe/controller/repos" in
  if Stdlib.Sys.file_exists folder && Stdlib.Sys.is_directory folder then
    let files = Stdlib.Sys.readdir folder in
    if Array.length files = 0 then (Log.err "no repos"; exit 1;);
    Array.fold files ~init:[] ~f:(fun acc f -> List.append acc [Printf.sprintf "%s/%s" folder f |> handle_repo])
  else (Log.err "/var/cythe/controller/repos doesn't exist"; exit 1;)

let parse_workers : Types.worker list =
  let handle_worker (path : string) : Types.worker =
    let map = to_map path in

    let name   = get_val map "name"   path |> len_validate "name"   path in
    let ip     = get_val map "ip"     path |> len_validate "ip"     path in
    let secret = get_val map "secret" path |> len_validate "secret" path in
    let port   = try get_val map "port" path |> Int.of_string with Failure _ -> Printf.sprintf "invalid port value in %s" path |> Log.err; exit 1 in


    {name = name; ip = ip; port = port; secret = secret}
  in


  let folder = "/var/cythe/controller/workers" in
  if Stdlib.Sys.file_exists folder && Stdlib.Sys.is_directory folder then
    let files = Stdlib.Sys.readdir folder in
    if Array.length files = 0 then (Log.err "no workers"; exit 1;);
    Array.fold files ~init:[] ~f:(fun acc f -> List.append acc [Printf.sprintf "%s/%s" folder f |> handle_worker])
  else (Log.err "/var/cythe/controller/workers doesn't exist"; exit 1;)

let load = 
  let config = parse_config in
  let repos = parse_repos in
  let workers = parse_workers in

  Log.info (Printf.sprintf "port = %d, await = %b" config.port config.await);
  List.iter repos ~f:(fun r -> Printf.printf "name = %s, org = %s, secret = %s\n" r.name r.org r.secret);
  List.iter workers ~f:(fun w -> Printf.printf "name = %s, ip = %s, port = %d, secret = %s\n" w.name w.ip w.port w.secret);
