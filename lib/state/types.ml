type config = {
  port : int;
  await: bool;
}

type repo = {
  name : string;
  org: string;
  secret : string;
}

type worker = {
  name : string;
  ip : string;
  port : int;
  secret : string;
}
