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
  let map = to_map "/var/cythe/controller/config" in
  let port  = try Map.find map "port"  |> Option.value ~default:"8091" |> Int.of_string  with Failure e -> Printf.sprintf "invalid port value"  |> Log.warn; 8091 in
  let await = try Map.find map "await" |> Option.value ~default:"true" |> Bool.of_string with Failure _ -> Printf.sprintf "invalid await value" |> Log.warn; true in
  {port = port; await = await}

let load = 
  let config = parse_config in
  Log.info (Printf.sprintf "port = %d, await = %b" config.port config.await)
  (* let config = parse_config in *)
