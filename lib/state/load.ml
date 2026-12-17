open Core

let to_map (path : string) : string String.Map.t=
 (* Iter lines, and split on = *)
  List.fold 
  (In_channel.read_lines path) 
  ~init:String.Map.empty 
  ~f:(fun acc l -> 
    let (k, v) = match String.lsplit2 l ~on:'=' with | Some (k,v) -> (k,v) | None -> Printf.sprintf "invalid %s line: %s" path l |> Log.err false ; exit 1; in 
    acc |> Map.set ~key:k ~data:v)


let get_val (map : string String.Map.t) (key : string) (path : string) : string =
  match Map.find map key with
  | Some v -> v 
  | None -> Printf.sprintf "missing name in %s" path |> Log.err false; exit 1

let len_validate (key : string) (path : string) (v : string) : string =
  if String.length v = 0 then (Printf.sprintf "invalid key %s in %s" key path |> Log.err false; exit 1); v



let parse_config : Types.config = 
  let file = "/var/cythe/controller/config" in
  if Stdlib.Sys.file_exists file then
    let map = to_map file in
    let port  = try Map.find map "port"  |> Option.value ~default:"8091" |> Int.of_string  with Failure _ -> Log.warn false "invalid port value"; 8091 in
    let await = try Map.find map "await" |> Option.value ~default:"true" |> Bool.of_string with Failure _ -> Log.warn false "invalid await value"; true in
    {port = port; await = await}
  else {port = 8091; await = true}


let parse_repos : Types.repo list =
  let handle_repo (path : string) : Types.repo =
    let map = to_map path in
    let name   = get_val map "name"   path |> len_validate "name"   path in
    let username    = get_val map "username"    path |> len_validate "username"    path in
    let secret = get_val map "secret" path |> len_validate "secret" path in
    {name = name; username = username; secret = secret}
  in

  let folder = "/var/cythe/controller/repos" in
  if Stdlib.Sys.file_exists folder && Stdlib.Sys.is_directory folder then
    let files = Stdlib.Sys.readdir folder in
    if Array.length files = 0 then (Log.err false "no repos"; exit 1;);
    Array.fold files ~init:[] ~f:(fun acc f -> List.append acc [Printf.sprintf "%s/%s" folder f |> handle_repo])
  else (Log.err false "/var/cythe/controller/repos doesn't exist"; exit 1;)

let parse_workers : Types.worker list =
  let handle_worker (path : string) : Types.worker =
    let map = to_map path in

    let name   = get_val map "name"   path |> len_validate "name"   path in
    let ip     = get_val map "ip"     path |> len_validate "ip"     path in
    let secret = get_val map "secret" path |> len_validate "secret" path in
    let port   = try get_val map "port" path |> Int.of_string with Failure _ -> Printf.sprintf "invalid port value in %s" path |> Log.err false; exit 1 in


    {name = name; ip = ip; port = port; secret = secret}
  in


  let folder = "/var/cythe/controller/workers" in
  if Stdlib.Sys.file_exists folder && Stdlib.Sys.is_directory folder then
    let files = Stdlib.Sys.readdir folder in
    if Array.length files = 0 then (Log.err false "no workers"; exit 1;);
    Array.fold files ~init:[] ~f:(fun acc f -> List.append acc [Printf.sprintf "%s/%s" folder f |> handle_worker])
  else (Log.err false "/var/cythe/controller/workers doesn't exist"; exit 1;)

let load : (Types.config * Types.repo list * Types.worker list) = (parse_config, parse_repos, parse_workers)
