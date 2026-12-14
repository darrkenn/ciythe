type config = {
  port : int;
  await: bool;
}

type repo = {
  name : string;
  org: string;
  url : string;
  secret : string;
}

type worker = {
  name : string;
  ip : string;
  port : int;
  secret : string;
}
