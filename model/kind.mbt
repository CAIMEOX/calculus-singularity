///|
#derive(Eq, ToJson, @json.FromJson)
pub(all) enum Formula {
  Atom(String)
  Implication(Formula, Formula)
  And(Formula, Formula)
  Or(Formula, Formula)
  Neg(Formula)
}

///|
#derive(Eq, ToJson, @json.FromJson)
pub(all) enum ToolToken {
  Pi1
  Pi2
}

///|
#derive(Eq, ToJson, @json.FromJson)
pub(all) enum EntityKind {
  Wall
  Term(Formula)
  Token(ToolToken)
  SpaceBox(Int32)
}

///|
#derive(Eq, ToJson, @json.FromJson)
pub(all) struct Position {
  x : Int32
  y : Int32
}

///|
#derive(ToJson, @json.FromJson, Eq)
pub(all) struct Box {
  id : String
  kind : EntityKind
  position : Position
}

///|
#derive(Eq, ToJson, @json.FromJson)
pub(all) enum Direction {
  Up = 0
  Down = 1
  Left = 2
  Right = 3
}
