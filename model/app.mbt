///|
pub fn key_to_direction(key : String) -> Direction? {
  match key {
    "ArrowUp" | "w" | "W" => Some(Up)
    "ArrowDown" | "s" | "S" => Some(Down)
    "ArrowLeft" | "a" | "A" => Some(Left)
    "ArrowRight" | "d" | "D" => Some(Right)
    _ => None
  }
}

///|
pub(all) enum KeyAction {
  None
  Undo
  Reset
  OpenBackups
  CloseBackups
  OpenMenu
} derive(Eq)

///|
pub fn key_control_action(
  key : String,
  ctrl : Bool,
  meta : Bool,
  is_solved : Bool,
  show_backups : Bool,
) -> KeyAction {
  if show_backups {
    match key {
      "Escape" | "b" | "B" => CloseBackups
      _ => None
    }
  } else if is_solved {
    None
  } else {
    match key {
      "z" | "Z" => Undo
      "r" | "R" if !ctrl && !meta => Reset
      "b" | "B" => OpenBackups
      "Escape" => OpenMenu
      _ => None
    }
  }
}

///|
fn apply_replay_inner(
  model : GameModel,
  moves : Array[Direction],
  index : Int,
) -> GameModel {
  if index >= moves.length() {
    model
  } else {
    apply_replay_inner(update_model(model, moves[index]), moves, index + 1)
  }
}

///|
pub fn apply_replay(level : Level, moves : Array[Direction]) -> GameModel {
  apply_replay_inner(reset_level(level), moves, 0)
}

///|
pub(all) struct ReplayData {
  levelId : Int
  timestamp : Int
  moves : Array[Direction]
} derive(ToJson, @json.FromJson)

///|
pub fn save_replay(
  level_id : Int,
  timestamp : Int,
  moves : Array[Direction],
) -> String {
  let replay : ReplayData = { levelId: level_id, timestamp, moves }
  replay.to_json().stringify()
}

///|
pub fn load_replay(data : String) -> ReplayData? {
  Some(@json.from_json(@json.parse(data))) catch {
    _ => None
  }
}

///|
fn pos(x : Int, y : Int) -> Position {
  { x, y }
}

///|
fn atom(name : String) -> Formula {
  Atom(name)
}

///|
fn imp(left : Formula, right : Formula) -> Formula {
  Implication(left, right)
}

///|
fn conj(left : Formula, right : Formula) -> Formula {
  And(left, right)
}

///|
fn neg(inner : Formula) -> Formula {
  Neg(inner)
}

///|
fn wall_box(id : String, x : Int, y : Int) -> Box {
  { id, kind: Wall, position: pos(x, y) }
}

///|
fn term_box(id : String, formula : Formula, x : Int, y : Int) -> Box {
  { id, kind: Term(formula), position: pos(x, y) }
}

///|
fn token_box(id : String, token : ToolToken, x : Int, y : Int) -> Box {
  { id, kind: Token(token), position: pos(x, y) }
}

///|
fn goal(id : String, formula : Formula, x : Int, y : Int) -> Target {
  { id, position: pos(x, y), requiredKind: Some(Term(formula)) }
}

///|
fn level_axiom() -> Level {
  {
    id: 1,
    name: "Axiom",
    description: "Push Atom A into A's target.",
    width: 5,
    height: 3,
    playerStart: pos(0, 1),
    boxes: [
      wall_box("box_0_0", 0, 0),
      wall_box("box_1_0", 1, 0),
      wall_box("box_2_0", 2, 0),
      wall_box("box_3_0", 3, 0),
      wall_box("box_4_0", 4, 0),
      wall_box("box_4_2", 4, 2),
      wall_box("box_3_2", 3, 2),
      wall_box("box_0_2", 0, 2),
      wall_box("box_2_2", 2, 2),
      wall_box("box_1_2", 1, 2),
      term_box("box_1_1", atom("A"), 1, 1),
    ],
    targets: [goal("target_4_1", atom("A"), 4, 1)],
  }
}

///|
fn level_introduction_and() -> Level {
  {
    id: 2,
    name: "Axiom of Conjunction",
    description: "Push Atom A into Atom B against the wall to form (A ∧ B).",
    width: 5,
    height: 4,
    playerStart: pos(2, 2),
    boxes: [
      wall_box("box_0_0", 0, 0),
      wall_box("box_1_0", 1, 0),
      wall_box("box_2_0", 2, 0),
      wall_box("box_3_0", 3, 0),
      wall_box("box_4_0", 4, 0),
      wall_box("box_4_1", 4, 1),
      wall_box("box_4_2", 4, 2),
      wall_box("box_4_3", 4, 3),
      wall_box("box_0_3", 0, 3),
      wall_box("box_3_3", 3, 3),
      term_box("box_1_2", atom("A"), 1, 2),
      term_box("box_2_1", atom("B"), 2, 1),
    ],
    targets: [goal("target_3_1", conj(atom("A"), atom("B")), 3, 1)],
  }
}

///|
fn level_implication() -> Level {
  {
    id: 3,
    name: "Implication",
    description: "Use the implication box to derive 'X' from 'A'.",
    width: 5,
    height: 5,
    playerStart: pos(0, 0),
    boxes: [
      term_box("box_7", imp(atom("A"), atom("X")), 1, 2),
      term_box("box_8", atom("A"), 3, 2),
      wall_box("box_9", 2, 2),
      wall_box("box_11", 4, 1),
    ],
    targets: [goal("target_0", atom("X"), 2, 1)],
  }
}

///|
fn level_composition() -> Level {
  {
    id: 4,
    name: "Composition",
    description: "Implication can be composed!",
    width: 6,
    height: 5,
    playerStart: pos(2, 2),
    boxes: [
      term_box("box_1", atom("A"), 3, 1),
      term_box("box_2", imp(atom("A"), atom("B")), 1, 2),
      term_box("box_3", imp(atom("B"), atom("C")), 3, 3),
      wall_box("box_22", 0, 0),
      wall_box("box_24", 2, 0),
      wall_box("box_28", 1, 3),
      wall_box("box_31", 4, 2),
      wall_box("box_33", 4, 1),
      wall_box("box_37", 1, 0),
      wall_box("box_38", 0, 3),
      wall_box("box_40", 1, 4),
    ],
    targets: [goal("target_0", atom("C"), 4, 3)],
  }
}

///|
fn level_maze() -> Level {
  let a = atom("A")
  let y = atom("Y")
  let z = atom("Z")
  {
    id: 5,
    name: "Maze",
    description: "Order does matter",
    width: 7,
    height: 7,
    playerStart: pos(5, 3),
    boxes: [
      wall_box("box_1", 1, 2),
      wall_box("box_2", 3, 2),
      term_box("box_3", imp(a, imp(imp(a, y), z)), 1, 3),
      term_box("box_4", imp(a, y), 2, 3),
      term_box("box_5", a, 4, 3),
      wall_box("box_6", 3, 4),
      wall_box("box_16", 0, 3),
      wall_box("box_19", 0, 5),
      wall_box("box_21", 0, 4),
      wall_box("box_24", 1, 1),
      term_box("box_25", z, 2, 4),
      wall_box("box_26", 2, 0),
      wall_box("box_27", 3, 1),
      wall_box("box_29", 1, 0),
      wall_box("box_30", 3, 0),
      wall_box("box_31", 0, 2),
      wall_box("box_35", 5, 4),
      wall_box("box_37", 5, 6),
      wall_box("box_38", 4, 6),
      wall_box("box_39", 3, 6),
      wall_box("box_42", 0, 6),
      term_box("box_45", imp(a, atom("B")), 4, 5),
      term_box("box_46", imp(atom("B"), a), 1, 5),
      wall_box("box_48", 4, 1),
      wall_box("box_49", 5, 1),
      wall_box("box_51", 6, 1),
      wall_box("box_52", 6, 2),
    ],
    targets: [goal("target_0", z, 2, 1)],
  }
}

///|
fn level_symmetry() -> Level {
  let a = atom("A")
  let b = atom("B")
  let c = atom("C")
  let z = atom("Z")
  {
    id: 6,
    name: "Symmetry",
    description: "And is not commutative by default.",
    width: 8,
    height: 7,
    playerStart: pos(3, 0),
    boxes: [
      wall_box("box_1", 0, 2),
      wall_box("box_2", 1, 2),
      wall_box("box_3", 2, 2),
      wall_box("box_4", 4, 2),
      wall_box("box_5", 5, 2),
      wall_box("box_6", 6, 2),
      wall_box("box_7", 7, 2),
      wall_box("box_8", 4, 4),
      wall_box("box_9", 4, 3),
      wall_box("box_10", 2, 3),
      wall_box("box_11", 2, 4),
      wall_box("box_12", 2, 5),
      wall_box("box_14", 4, 5),
      wall_box("box_15", 3, 6),
      wall_box("box_16", 2, 6),
      wall_box("box_17", 4, 6),
      term_box("box_18", a, 4, 1),
      term_box("box_19", b, 1, 1),
      term_box("box_20", c, 6, 1),
      term_box("box_21", imp(z, conj(a, b)), 2, 1),
      term_box("box_22", imp(conj(c, conj(b, a)), z), 5, 1),
    ],
    targets: [goal("target_0", conj(a, b), 3, 5)],
  }
}

///|
fn level_elimination_and() -> Level {
  {
    id: 7,
    name: "Elimination And",
    description: "Extract components from an 'A ∧ B' box.",
    width: 6,
    height: 6,
    playerStart: pos(1, 2),
    boxes: [
      wall_box("box_1", 0, 0),
      wall_box("box_2", 1, 0),
      wall_box("box_3", 2, 0),
      wall_box("box_4", 3, 0),
      wall_box("box_5", 4, 0),
      wall_box("box_6", 5, 0),
      wall_box("box_7", 5, 1),
      wall_box("box_8", 5, 2),
      wall_box("box_9", 5, 4),
      wall_box("box_10", 5, 3),
      wall_box("box_11", 5, 5),
      wall_box("box_12", 4, 5),
      wall_box("box_13", 3, 5),
      wall_box("box_14", 2, 5),
      wall_box("box_17", 0, 4),
      wall_box("box_18", 0, 3),
      wall_box("box_19", 0, 2),
      wall_box("box_20", 0, 1),
      wall_box("box_22", 3, 2),
      term_box("box_23", conj(atom("A"), atom("B")), 2, 2),
      token_box("box_25", Pi2, 3, 3),
      token_box("box_26", Pi1, 2, 1),
      wall_box("box_27", 1, 4),
      wall_box("box_28", 2, 4),
    ],
    targets: [goal("target_0", atom("B"), 4, 1)],
  }
}

///|
fn level_assoc() -> Level {
  let a = atom("A")
  let b = atom("B")
  let c = atom("C")
  {
    id: 8,
    name: "Associativity",
    description: "Proposition as resource.",
    width: 6,
    height: 5,
    playerStart: pos(2, 1),
    boxes: [
      term_box("box_2", conj(conj(a, b), c), 2, 2),
      token_box("box_3", Pi1, 1, 3),
      token_box("box_4", Pi2, 3, 3),
      term_box("box_7", c, 3, 0),
      term_box("box_8", conj(conj(a, c), b), 1, 0),
      token_box("box_9", Pi1, 1, 1),
      wall_box("box_14", 5, 3),
      wall_box("box_15", 0, 3),
      wall_box("box_16", 5, 0),
      wall_box("box_17", 5, 1),
      wall_box("box_18", 5, 2),
      wall_box("box_19", 5, 4),
      wall_box("box_20", 0, 4),
      wall_box("box_22", 4, 1),
    ],
    targets: [goal("target_0", conj(a, conj(b, c)), 4, 0)],
  }
}

///|
fn level_introduction_neg() -> Level {
  {
    id: 9,
    name: "Introduction Negation",
    description: "¬ box can be combined with other box.",
    width: 4,
    height: 4,
    playerStart: pos(2, 3),
    boxes: [
      term_box("box_1", neg(atom("?")), 1, 1),
      term_box("box_2", atom("A"), 0, 2),
      term_box("box_3", atom("B"), 2, 2),
      wall_box("box_10", 1, 0),
      wall_box("box_11", 0, 0),
      term_box("box_12", atom("A"), 2, 1),
      wall_box("box_3_0", 3, 0),
      wall_box("box_3_1", 3, 1),
    ],
    targets: [goal("target_0", neg(atom("A")), 0, 1)],
  }
}

///|
let levels : Array[Level] = [
  level_axiom(),
  level_introduction_and(),
  level_implication(),
  level_composition(),
  level_maze(),
  level_symmetry(),
  level_elimination_and(),
  level_assoc(),
  level_introduction_neg(),
]

///|
pub fn get_levels() -> Array[Level] {
  levels
}
