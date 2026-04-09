///|
pub(all) enum Formula {
  Atom(String)
  Implication(Formula, Formula)
  And(Formula, Formula)
  Or(Formula, Formula)
  Neg(Formula)
} derive(Eq, ToJson, @json.FromJson)

///|
pub(all) enum ToolToken {
  Pi1
  Pi2
} derive(Eq, ToJson, @json.FromJson)

///|
pub(all) enum EntityKind {
  Wall
  Term(Formula)
  Token(ToolToken)
  SpaceBox(Int)
} derive(Eq, ToJson, @json.FromJson)

///|
pub(all) struct Position {
  x : Int
  y : Int
} derive(Eq, ToJson, @json.FromJson)

///|
pub(all) struct Box {
  id : String
  kind : EntityKind
  position : Position
} derive(ToJson, @json.FromJson, Eq)

///|
impl Show for Formula with to_string(self) {
  match self {
    Atom(name) => name
    Implication(left, right) => "(\{left} -> \{right})"
    And(left, right) => "(\{left} & \{right})"
    Or(left, right) => "(\{left} | \{right})"
    Neg(inner) => "~\{inner}"
  }
}

///|
impl Show for Formula with output(self, logger) {
  logger.write_string(self.to_string())
}

///|
impl Show for ToolToken with to_string(self) {
  match self {
    Pi1 => "π₁"
    Pi2 => "π₂"
  }
}

///|
impl Show for ToolToken with output(self, logger) {
  logger.write_string(self.to_string())
}

///|
impl Show for EntityKind with to_string(self) {
  match self {
    Wall => "Wall"
    Term(formula) => formula.to_string()
    Token(token) => token.to_string()
    SpaceBox(index) => "Space \{index}"
  }
}

///|
impl Show for EntityKind with output(self, logger) {
  logger.write_string(self.to_string())
}

///|
pub(all) enum Direction {
  Up = 0
  Down = 1
  Left = 2
  Right = 3
} derive(Eq, ToJson, @json.FromJson)
