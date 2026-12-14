open Lwt
open Cohttp
open Cohttp_lwt_unix

(* let hook (await : bool) (repos : State.Types.repo list) (workers : State.Types.worker list) : ((Response.t * Server.body)) t = *)
let hook (await : bool) (repos : State.Types.repo list) (workers : State.Types.worker list) : ((Response.t * Server.body)) t =

  ignore (Lwt_io.printf "bool: %b\n" await);
  Server.respond_not_found ()


let server (config : State.Types.config) (repos : State.Types.repo list) (workers : State.Types.worker list) =
  let callback _conn req body =
    let path = req |> Request.uri |> Uri.path in
    let meth = req |> Request.meth |> Code.string_of_method in

    (* ignore(Lwt_io.printf "uri = %s, meth = %s\n" uri meth); *)

    match (meth, path) with
    | ("GET", "/api/hook") -> hook false repos workers
    | _ -> Server.respond_not_found ()


    (* if meth = "POST" && uri = "/api/hook" then *)
      (* print_endline "hi"; *)
      (* Server.respond_not_found () *)
    (* else  *)
      (* Server.respond_not_found () *)
  in
  Server.create ~mode:(`TCP (`Port config.port)) (Server.make ~callback ())
