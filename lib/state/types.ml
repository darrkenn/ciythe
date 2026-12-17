type config = {
  port : int;
  await: bool;
}

type repo = {
  name : string;
  username: string;
  secret : string;
}

type worker = {
  name : string;
  ip : string;
  port : int;
  secret : string;
}
