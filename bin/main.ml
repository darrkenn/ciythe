let () = 
  let (config, repos, workers) = State.Load.load in 
  ignore (Server.server config repos workers |> Lwt_main.run);
