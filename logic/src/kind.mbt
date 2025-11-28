///|
pub(all) enum Kind {
  Wall
  Atom(String)
  Implication(Kind, Kind)
  And(Kind, Kind)
  Neg(Kind)
  Pi1
  Pi2
} derive(Eq, ToJson, @json.FromJson)

///|
struct Position {
  x : Int
  y : Int
} derive(Eq, ToJson, @json.FromJson)

///|
struct Box {
  id : String
  kind : Kind
  position : Position
} derive(ToJson, FromJson, Eq)

///|
impl Show for Kind with to_string(self) {
  match self {
    Kind::Wall => "Wall"
    Kind::Atom(name) => name
    Kind::Implication(left, right) => "(\{left} -> \{right})"
    Kind::And(left, right) => "(\{left} & \{right})"
    Kind::Pi1 => "π₁"
    Kind::Pi2 => "π₂"
    Kind::Neg(i) => "~\{i}"
  }
}

///|
impl Show for Kind with output(self, logger) {
  logger.write_string(self.to_string())
}

///|
enum Direction {
  Up
  Down
  Left
  Right
} derive(Eq)


