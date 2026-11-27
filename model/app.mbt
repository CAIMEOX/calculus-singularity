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
#derive(Eq)
pub(all) enum KeyAction {
  None
  Undo
  Reset
  OpenBackups
  CloseBackups
  OpenMenu
}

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
  index : Int32,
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
#derive(ToJson, @json.FromJson)
pub(all) struct ReplayData {
  levelId : Int32
  timestamp : Int32
  moves : Array[Direction]
}

///|
pub fn save_replay(
  level_id : Int32,
  timestamp : Int32,
  moves : Array[Direction],
) -> String {
  let replay : ReplayData = { levelId: level_id, timestamp, moves, }
  @json.to_json(replay).stringify()
}

///|
pub fn load_replay(data : String) -> ReplayData? {
  Some(@json.from_json(@json.parse(data))) catch {
    _ => None
  }
}

///|
fn pos(x : Int32, y : Int32) -> Position {
  { x, y, }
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
fn disj(left : Formula, right : Formula) -> Formula {
  Or(left, right)
}

///|
fn neg(inner : Formula) -> Formula {
  Neg(inner)
}

///|
fn wall_box(id : String, x : Int32, y : Int32) -> Box {
  { id, kind: Wall, position: pos(x, y), }
}

///|
fn opening_at(door : SpaceOpening?, coordinate : Int32) -> Bool {
  door is Some({ offset, .. }) && offset == coordinate
}

///|
fn walled_room(room : Space) -> Space {
  let last_x = room.width - 1
  let last_y = room.height - 1
  let border = []
  for y in 0..<room.height {
    for x in 0..<room.width {
      let edge = x == 0 || x == last_x || y == 0 || y == last_y
      let doorway = (x == 0 && opening_at(room.openings.left, y)) ||
        (x == last_x && opening_at(room.openings.right, y)) ||
        (y == 0 && opening_at(room.openings.top, x)) ||
        (y == last_y && opening_at(room.openings.bottom, x))
      if edge && !doorway {
        border.push(wall_box("rim_\{x}_\{y}", x, y))
      }
    }
  }
  { ..room, boxes: [..border, ..room.boxes], }
}

///|
fn term_box(id : String, formula : Formula, x : Int32, y : Int32) -> Box {
  { id, kind: Term(formula), position: pos(x, y), }
}

///|
fn token_box(id : String, token : ToolToken, x : Int32, y : Int32) -> Box {
  { id, kind: Token(token), position: pos(x, y), }
}

///|
fn space_box(id : String, space : Int32, x : Int32, y : Int32) -> Box {
  { id, kind: SpaceBox(space), position: pos(x, y), }
}

///|
fn goal(id : String, formula : Formula, x : Int32, y : Int32) -> Target {
  { id, position: pos(x, y), requiredKind: Some(Term(formula)), }
}

///|
priv struct RootLevelDef {
  id : Int32
  name : String
  description : String
  width : Int32
  height : Int32
  playerStart : Position
  boxes : Array[Box]
  targets : Array[Target]
}

///|
fn single_space_level(def : RootLevelDef) -> Level {
  make_single_space_level(
    def.id,
    def.name,
    def.description,
    def.width,
    def.height,
    def.playerStart,
    def.boxes,
    def.targets,
  )
}

///|
fn level_axiom() -> Level {
  single_space_level({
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
  })
}

///|
fn level_introduction_and() -> Level {
  single_space_level({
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
  })
}

///|
fn level_implication() -> Level {
  single_space_level({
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
  })
}

///|
fn level_composition() -> Level {
  single_space_level({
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
  })
}

///|
fn level_maze() -> Level {
  let a = atom("A")
  let y = atom("Y")
  let z = atom("Z")
  single_space_level({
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
  })
}

///|
fn level_symmetry() -> Level {
  let a = atom("A")
  let b = atom("B")
  let c = atom("C")
  let z = atom("Z")
  single_space_level({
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
  })
}

///|
fn level_elimination_and() -> Level {
  single_space_level({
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
  })
}

///|
fn level_assoc() -> Level {
  let a = atom("A")
  let b = atom("B")
  let c = atom("C")
  single_space_level({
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
  })
}

///|
fn level_introduction_neg() -> Level {
  single_space_level({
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
  })
}

///|
fn level_double_negation() -> Level {
  let a = atom("A")
  let b = atom("B")
  let p = atom("P")
  let q = atom("Q")
  let not_not_ab = neg(neg(conj(neg(a), neg(b))))
  single_space_level({
    id: 10,
    name: "Double Negation",
    description: "¬(¬A) is not equivalent to A",
    width: 6,
    height: 5,
    playerStart: pos(0, 2),
    boxes: [
      term_box("box_1", imp(p, neg(conj(neg(a), neg(b)))), 2, 1),
      term_box("box_2", neg(atom("?")), 2, 2),
      wall_box("box_5", 3, 3),
      wall_box("box_6", 1, 1),
      term_box("box_8", p, 1, 2),
      term_box("box_10", imp(not_not_ab, q), 4, 3),
      term_box("box_12", imp(conj(neg(a), neg(b)), q), 2, 3),
      wall_box("box_15", 0, 4),
      wall_box("box_23", 5, 2),
      wall_box("box_25", 0, 3),
    ],
    targets: [goal("target_4_1", q, 4, 1)],
  })
}

///|
fn level_multi_goals() -> Level {
  let p = atom("P")
  let q = atom("Q")
  single_space_level({
    id: 11,
    name: "Multi Goals",
    description: "One more grid",
    width: 6,
    height: 7,
    playerStart: pos(3, 3),
    boxes: [
      wall_box("box_1", 5, 2),
      wall_box("box_2", 5, 3),
      wall_box("box_3", 5, 4),
      wall_box("box_4", 5, 5),
      wall_box("box_5", 4, 5),
      wall_box("box_6", 3, 5),
      wall_box("box_7", 3, 6),
      wall_box("box_8", 2, 6),
      wall_box("box_9", 1, 6),
      wall_box("box_10", 0, 6),
      wall_box("box_13", 0, 3),
      wall_box("box_14", 0, 2),
      wall_box("box_15", 4, 2),
      wall_box("box_16", 3, 2),
      wall_box("box_17", 3, 1),
      wall_box("box_18", 3, 0),
      wall_box("box_19", 2, 0),
      wall_box("box_20", 1, 0),
      wall_box("box_21", 0, 0),
      term_box("box_23", p, 3, 4),
      term_box("box_24", q, 1, 2),
      wall_box("box_26", 0, 4),
      term_box("box_28", imp(q, p), 1, 1),
      term_box("box_30", imp(p, q), 0, 1),
      wall_box("box_31", 0, 5),
    ],
    targets: [goal("target_2_1", p, 2, 1), goal("target_1_3", q, 1, 3)],
  })
}

///|
fn level_heart() -> Level {
  let x = atom("X")
  let y = atom("Y")
  single_space_level({
    id: 12,
    name: "Heart",
    description: "Around the corner",
    width: 8,
    height: 8,
    playerStart: pos(4, 1),
    boxes: [
      wall_box("box_1", 4, 0),
      wall_box("box_2", 5, 0),
      wall_box("box_3", 3, 0),
      wall_box("box_4", 3, 1),
      wall_box("box_5", 3, 2),
      wall_box("box_6", 3, 3),
      wall_box("box_7", 4, 3),
      wall_box("box_8", 6, 0),
      wall_box("box_10", 7, 1),
      wall_box("box_11", 7, 2),
      wall_box("box_12", 7, 3),
      wall_box("box_13", 7, 4),
      wall_box("box_14", 4, 4),
      wall_box("box_15", 3, 4),
      wall_box("box_16", 2, 3),
      wall_box("box_17", 1, 3),
      wall_box("box_18", 0, 4),
      wall_box("box_19", 0, 5),
      wall_box("box_20", 0, 6),
      wall_box("box_21", 1, 7),
      wall_box("box_22", 2, 7),
      wall_box("box_23", 3, 7),
      wall_box("box_24", 4, 7),
      wall_box("box_25", 5, 7),
      wall_box("box_26", 6, 7),
      wall_box("box_27", 7, 7),
      wall_box("box_28", 7, 6),
      wall_box("box_30", 7, 5),
      term_box("box_31", x, 5, 2),
      term_box("box_32", y, 2, 5),
      term_box("box_33", x, 5, 5),
      token_box("box_34", Pi1, 5, 6),
      term_box("box_35", x, 6, 6),
      wall_box("box_36", 0, 3),
      wall_box("box_37", 0, 7),
      wall_box("box_38", 7, 0),
    ],
    targets: [goal("target_2_6", x, 2, 6), goal("target_3_6", y, 3, 6)],
  })
}

///|
fn level_how_did_we_get_here() -> Level {
  let a = atom("A")
  let b = atom("B")
  let p = atom("P")
  let r = atom("R")
  let s = atom("S")
  single_space_level({
    id: 13,
    name: "How Did We Get Here? (by Asterless)",
    description: "Loop and swap out",
    width: 7,
    height: 5,
    playerStart: pos(3, 3),
    boxes: [
      term_box("box_6", a, 2, 3),
      term_box("box_12", conj(b, a), 1, 2),
      term_box("box_15", imp(a, b), 2, 2),
      token_box("box_17", Pi1, 5, 2),
      wall_box("box_21", 3, 1),
      wall_box("box_24", 3, 2),
      term_box("box_25", imp(b, a), 4, 2),
      term_box("box_34", p, 4, 3),
      term_box("box_35", neg(atom("?")), 1, 1),
      term_box("box_36", conj(r, s), 4, 1),
      term_box("box_37", r, 2, 1),
      token_box("box_40", Pi2, 5, 1),
    ],
    targets: [
      goal("target_6_0", conj(a, b), 6, 0),
      goal("target_0_0", neg(p), 0, 0),
      goal("target_3_0", conj(s, r), 3, 0),
    ],
  })
}

///|
fn level_introduction_or() -> Level {
  let a = atom("A")
  let b = atom("B")
  let q = atom("Q")
  single_space_level({
    id: 14,
    name: "Introduction Or",
    description: "Build A ∨ B, then combine two branches into one proof.",
    width: 7,
    height: 5,
    playerStart: pos(1, 2),
    boxes: [
      wall_box("box_0_0", 0, 0),
      wall_box("box_1_0", 1, 0),
      wall_box("box_2_0", 2, 0),
      wall_box("box_3_0", 3, 0),
      wall_box("box_4_0", 4, 0),
      wall_box("box_5_0", 5, 0),
      wall_box("box_6_0", 6, 0),
      wall_box("box_0_1", 0, 1),
      wall_box("box_6_1", 6, 1),
      wall_box("box_0_2", 0, 2),
      wall_box("box_5_2", 5, 2),
      wall_box("box_6_2", 6, 2),
      wall_box("box_0_3", 0, 3),
      wall_box("box_6_3", 6, 3),
      wall_box("box_0_4", 0, 4),
      wall_box("box_1_4", 1, 4),
      wall_box("box_2_4", 2, 4),
      wall_box("box_3_4", 3, 4),
      wall_box("box_4_4", 4, 4),
      wall_box("box_5_4", 5, 4),
      wall_box("box_6_4", 6, 4),
      term_box("box_or_schema", disj(atom("?"), b), 4, 1),
      term_box("box_atom_a", a, 5, 1),
      term_box("box_imp_aq", imp(a, q), 3, 2),
      term_box("box_imp_bq", imp(b, q), 4, 2),
    ],
    targets: [goal("target_5_1", q, 5, 1)],
  })
}

///|
fn level_spacebox_sandbox() -> Level {
  make_space_level(
    15,
    "SpaceBox Sandbox",
    "Push the room-box onto its outline. The marked doorways lead inside.",
    0,
    { space: 0, pos: pos(1, 1), },
    [
      {
        width: 6,
        height: 4,
        openings: { top: None, right: None, bottom: None, left: None, },
        boxes: [
          wall_box("box_0_0", 0, 0),
          wall_box("box_1_0", 1, 0),
          wall_box("box_2_0", 2, 0),
          wall_box("box_3_0", 3, 0),
          wall_box("box_4_0", 4, 0),
          wall_box("box_5_0", 5, 0),
          wall_box("box_0_1", 0, 1),
          wall_box("box_5_1", 5, 1),
          wall_box("box_0_2", 0, 2),
          wall_box("box_5_2", 5, 2),
          wall_box("box_0_3", 0, 3),
          wall_box("box_1_3", 1, 3),
          wall_box("box_2_3", 2, 3),
          wall_box("box_3_3", 3, 3),
          wall_box("box_4_3", 4, 3),
          wall_box("box_5_3", 5, 3),
          space_box("space_1_box", 1, 2, 1),
        ],
        targets: [
          {
            id: "target_space_1",
            position: pos(4, 1),
            requiredKind: Some(SpaceBox(1)),
          },
        ],
      },
      walled_room({
        width: 5,
        height: 5,
        openings: {
          top: None,
          right: None,
          bottom: Some(opening(2, "0:space_1_box")),
          left: Some(opening(2, "0:space_1_box")),
        },
        boxes: [
          term_box("inner_a", atom("A"), 1, 1),
          token_box("inner_pi1", Pi1, 3, 3),
        ],
        targets: [],
      }),
    ],
  )
}

///|
fn level_nested_space_stack() -> Level {
  make_space_level(
    16,
    "Nested Stack",
    "Enter four nested rooms through their left doorways, then push Q onto its outline.",
    0,
    { space: 0, pos: pos(2, 2), },
    [
      walled_room({
        width: 8,
        height: 5,
        openings: { top: None, right: None, bottom: None, left: None, },
        boxes: [
          space_box("space_1_box", 1, 6, 2),
          term_box("root_r", atom("R"), 3, 1),
        ],
        targets: [],
      }),
      walled_room({
        width: 5,
        height: 5,
        openings: {
          top: None,
          right: None,
          bottom: None,
          left: Some(opening(2, "0:space_1_box")),
        },
        boxes: [
          space_box("space_2_box", 2, 3, 2),
          term_box("inner_a", atom("A"), 2, 1),
        ],
        targets: [],
      }),
      walled_room({
        width: 5,
        height: 5,
        openings: {
          top: None,
          right: None,
          bottom: None,
          left: Some(opening(2, "1:space_2_box")),
        },
        boxes: [
          space_box("space_3_box", 3, 3, 2),
          token_box("inner_pi1", Pi1, 2, 1),
        ],
        targets: [],
      }),
      walled_room({
        width: 5,
        height: 5,
        openings: {
          top: None,
          right: None,
          bottom: None,
          left: Some(opening(2, "2:space_3_box")),
        },
        boxes: [
          space_box("space_4_box", 4, 3, 2),
          token_box("inner_pi2", Pi2, 2, 3),
        ],
        targets: [],
      }),
      walled_room({
        width: 5,
        height: 5,
        openings: {
          top: None,
          right: None,
          bottom: None,
          left: Some(opening(2, "3:space_4_box")),
        },
        boxes: [term_box("deep_q", atom("Q"), 2, 2)],
        targets: [goal("deep_goal", atom("Q"), 3, 2)],
      }),
    ],
  )
}

///|
fn level_cyclic_sandbox() -> Level {
  make_space_level(
    17,
    "Cyclic Sandbox",
    "The left doorway leads to the tile immediately left of the room-box. Move the room-box to guide A into the upper chamber.",
    0,
    { space: 0, pos: pos(1, 3), },
    [
      {
        width: 7,
        height: 7,
        openings: {
          top: Some(opening(3, "0:self_box")),
          right: None,
          bottom: None,
          left: Some(opening(3, "0:self_box")),
        },
        boxes: [
          wall_box("w00", 0, 0),
          wall_box("w10", 1, 0),
          wall_box("w20", 2, 0),
          wall_box("w40", 4, 0),
          wall_box("w50", 5, 0),
          wall_box("w60", 6, 0),
          wall_box("w01", 0, 1),
          wall_box("w61", 6, 1),
          wall_box("w02", 0, 2),
          wall_box("w12", 1, 2),
          wall_box("w22", 2, 2),
          wall_box("w42", 4, 2),
          wall_box("w52", 5, 2),
          wall_box("w62", 6, 2),
          wall_box("w64", 6, 4),
          wall_box("w05", 0, 5),
          wall_box("w65", 6, 5),
          wall_box("w06", 0, 6),
          wall_box("w16", 1, 6),
          wall_box("w26", 2, 6),
          wall_box("w36", 3, 6),
          wall_box("w46", 4, 6),
          wall_box("w56", 5, 6),
          wall_box("w66", 6, 6),
          wall_box("pin_right", 4, 3),
          space_box("self_box", 0, 3, 3),
          term_box("loop_a", atom("A"), 2, 3),
          token_box("loop_pi1", Pi1, 5, 5),
        ],
        targets: [goal("goal_a", atom("A"), 4, 1)],
      },
    ],
  )
}

///|
fn level_lambda_abstraction() -> Level {
  let parameter = conj(atom("A"), atom("B"))
  let result = atom("A")
  let vestibule_walls = [wall_box("projection_stop", 5, 4)]
  for y in 1..<3 {
    for x in 3..<6 {
      vestibule_walls.push(wall_box("vestibule_\{x}_\{y}", x, y))
    }
  }
  for y in 3..<6 {
    vestibule_walls.push(wall_box("vestibule_1_\{y}", 1, y))
  }
  make_space_level(
    18,
    "λ Abstraction",
    "Enter from the left and combine the x box with π₁. Bring the outer A ∧ B against the room's solid top face to merge the two boxes into A.",
    0,
    { space: 0, pos: pos(3, 3), },
    [
      walled_room({
        width: 7,
        height: 5,
        openings: closed_space_openings(),
        boxes: [
          wall_box("pin_right", 5, 3),
          space_box("projection_room", 1, 4, 3),
          term_box("outer_argument", parameter, 4, 2),
        ],
        targets: [goal("outer_result", result, 4, 3)],
      }),
      walled_room({
        width: 7,
        height: 7,
        openings: {
          ..closed_space_openings(),
          left: Some(opening(2, "0:projection_room")),
        },
        boxes: [
          ..vestibule_walls,
          term_box("assumption", parameter, 3, 4),
          token_box("projection", Pi1, 4, 4),
        ],
        targets: [],
      }),
    ],
    abstractions=[{ space: 1, parameter, parameterBoxId: Some("assumption"), }],
  )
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
  level_double_negation(),
  level_multi_goals(),
  level_heart(),
  level_how_did_we_get_here(),
  level_introduction_or(),
  level_spacebox_sandbox(),
  level_nested_space_stack(),
  level_cyclic_sandbox(),
  level_lambda_abstraction(),
]

///|
pub fn get_levels() -> Array[Level] {
  levels
}
