open Lwt
open Cohttp
open Cohttp_lwt_unix
open Core

let ( let* ) = Lwt.bind

let get_info (json : Yojson.Safe.t) : (string * string * string) option =
  let repository = json |> Yojson.Safe.Util.member "repository" in
  let name = repository |> Yojson.Safe.Util.member "name" |> Yojson.Safe.Util.to_string in
  let username = repository |> Yojson.Safe.Util.member "owner" |> Yojson.Safe.Util.member "username" |> Yojson.Safe.Util.to_string in
  let ref = json |> Yojson.Safe.Util.member "ref" |> Yojson.Safe.Util.to_string in

  match String.rsplit2 ref ~on:'/' with
  | Some (_,branch) -> Some (name, username, branch)
  | None -> None

let hook (await : bool) (repos : State.Types.repo list) (workers : State.Types.worker list) (headers: Header.t) (body : string) : ((Response.t * Server.body)) t =
  let json = body |> Yojson.Safe.from_string in
  Log.info true "received hook";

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
      Log.info true "valid signature";
      Server.respond_string ~body:"" ~status:`OK ()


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
  Server.create ~mode:(`TCP (`Port config.port)) (Server.make ~callback ())
