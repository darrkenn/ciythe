open Lwt
open Cohttp
open Cohttp_lwt_unix
open Core
open Lwt.Syntax

let get_info (json : Yojson.Safe.t) : (string * string * string) option =
  let repository = json |> Yojson.Safe.Util.member "repository" in
  let name = repository |> Yojson.Safe.Util.member "name" |> Yojson.Safe.Util.to_string in
  let username = repository |> Yojson.Safe.Util.member "owner" |> Yojson.Safe.Util.member "username" |> Yojson.Safe.Util.to_string in
  let ref = json |> Yojson.Safe.Util.member "ref" |> Yojson.Safe.Util.to_string in

  match String.rsplit2 ref ~on:'/' with
  | Some (_,branch) -> Some (name, username, branch)
  | None -> None

let repo_to_json (name : string) (username : string) (branch : string) : string =
  Printf.sprintf "{\"name\": \"%s\", \"username\": \"%s\", \"branch\": \"%s\"}" name username branch


let check_worker (name : string) (username : string) (branch : string) (worker : State.Types.worker) : bool t =
  let path = Printf.sprintf "http://%s:%d/api/exists" worker.ip worker.port in
  let body = repo_to_json name username branch |> Cohttp_lwt.Body.of_string in
  let* (resp, _) = Uri.of_string path |> Client.post ~body in
  match resp.status with
  | `OK ->  Lwt.return true
  | `Not_found -> Lwt.return false
  | s -> 
      Http.Status.to_int s |> Printf.sprintf "unknown status %d from worker" |> Log.warn true; 
      Lwt.return false


let hook (await : bool) (repos : State.Types.repo list) (workers : State.Types.worker list) (headers: Header.t) (body : string) : ((Response.t * Server.body)) t =
  let json = body |> Yojson.Safe.from_string in
  match Header.get headers "X-Hub-Signature-256" with
  | None -> 
      Log.warn true "recieved hook without X-Hub-Signature-256"; 
      Server.respond_error ~body:"" ~status:`Bad_request ()
  | Some header_val ->  

  match String.lsplit2 header_val ~on:'=' with 
  | None ->
      Log.warn true "hook has invalid X-Hub-Signature-256 layout";
      Server.respond_error ~body:"" ~status:`Bad_request ()
  | Some (_, signature) ->

  match get_info json with
  | None ->
      Log.warn true "hook has invalid branch";
      Server.respond_error ~body:"" ~status:`Bad_request ()
  | Some (name, username, branch) ->

  match List.find repos ~f:(fun r -> (String.equal name r.name) && (String.equal username r.username)) with
  | None ->
      Log.warn true "hook has invalid repo";
      Server.respond_error ~body:"" ~status:`Bad_request ()
  | Some repo ->
  
  match String.equal signature (Digestif.SHA256.(hmac_string ~key:repo.secret body |> to_hex)) with
  | false ->
      Log.warn true "hook has invalid signature";
      Server.respond_error ~body:"" ~status:`Bad_request ()
  | true ->
  let* response: State.Types.worker option = Lwt.catch (fun () -> let* worker = Lwt_list.find_s (check_worker name username branch) workers in Lwt.return_some worker) (fun _ -> Lwt.return None) in
  match response with
  | None ->
      Log.warn true "no workers available for repository";
      Server.respond_error ~body:"" ~status:`Internal_server_error ()
  | Some worker -> 
  let start_json = repo_to_json name username branch in
  let path = Printf.sprintf "http://%s:%d/api/start" worker.ip worker.port in

  let c_headers = Header.add (Header.init ()) "X-Cythe-Signature" Digestif.SHA512.(hmac_string ~key:worker.secret start_json |> to_hex) in
  let* (resp, _) = Uri.of_string path |> Client.post ~body:(Cohttp_lwt.Body.of_string start_json) ~headers: c_headers in
      
  match resp.status with
  | `OK -> 
      Printf.sprintf "start request to worker[%s] for repository[%s/%s] on branch [%s] succeeded" worker.name name username branch |> Log.info true;
      Server.respond_string ~body:"" ~status:`OK ()
  | _ -> 
      Printf.sprintf "start request to worker[%s] for repository[%s/%s] on branch [%s] failed" worker.name name username branch |> Log.info true;
      Server.respond_error ~body:"" ~status:`Internal_server_error ()

      


let server (config : State.Types.config) (repos : State.Types.repo list) (workers : State.Types.worker list) =
  let callback _conn req body =
    let path = req |> Request.uri |> Uri.path in
    let meth = req |> Request.meth |> Code.string_of_method in
    let headers = req |> Request.headers in

    let* webhook = body |> Cohttp_lwt.Body.to_string in

    match (meth, path) with
    | ("POST", "/api/hook") -> hook false repos workers headers webhook
    | _ -> Server.respond_not_found ()
  in
  Log.info true "started";
  Server.create ~mode:(`TCP (`Port config.port)) (Server.make ~callback ())
