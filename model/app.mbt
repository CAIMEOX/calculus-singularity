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
const KEY_ACTION_NONE = 0

///|
const KEY_ACTION_UNDO = 1

///|
const KEY_ACTION_RESET = 2

///|
const KEY_ACTION_OPEN_BACKUPS = 3

///|
const KEY_ACTION_CLOSE_BACKUPS = 4

///|
const KEY_ACTION_OPEN_MENU = 5

///|
pub fn key_action_none() -> Int {
  KEY_ACTION_NONE
}

///|
pub fn key_action_undo() -> Int {
  KEY_ACTION_UNDO
}

///|
pub fn key_action_reset() -> Int {
  KEY_ACTION_RESET
}

///|
pub fn key_action_open_backups() -> Int {
  KEY_ACTION_OPEN_BACKUPS
}

///|
pub fn key_action_close_backups() -> Int {
  KEY_ACTION_CLOSE_BACKUPS
}

///|
pub fn key_action_open_menu() -> Int {
  KEY_ACTION_OPEN_MENU
}

///|
pub fn key_control_action(
  key : String,
  ctrl : Bool,
  meta : Bool,
  is_solved : Bool,
  show_backups : Bool,
) -> Int {
  if show_backups {
    match key {
      "Escape" | "b" | "B" => KEY_ACTION_CLOSE_BACKUPS
      _ => KEY_ACTION_NONE
    }
  } else if is_solved {
    KEY_ACTION_NONE
  } else {
    match key {
      "z" | "Z" => KEY_ACTION_UNDO
      "r" | "R" if !ctrl && !meta => KEY_ACTION_RESET
      "b" | "B" => KEY_ACTION_OPEN_BACKUPS
      "Escape" => KEY_ACTION_OPEN_MENU
      _ => KEY_ACTION_NONE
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
let levels : Array[Level] = []

///|
fn construct_level(level : Json) -> Level {
  try! @json.from_json(level)
}

///|
fn initial_level() -> Unit {
  let axiom : Json = {
    "id": 1,
    "name": "Axiom",
    "description": "Push Atom A into A's target.",
    "width": 5,
    "height": 3,
    "playerStart": { "x": 0, "y": 1 },
    "boxes": [
      { "id": "box_0_0", "kind": "Wall", "position": { "x": 0, "y": 0 } },
      { "id": "box_1_0", "kind": "Wall", "position": { "x": 1, "y": 0 } },
      { "id": "box_2_0", "kind": "Wall", "position": { "x": 2, "y": 0 } },
      { "id": "box_3_0", "kind": "Wall", "position": { "x": 3, "y": 0 } },
      { "id": "box_4_0", "kind": "Wall", "position": { "x": 4, "y": 0 } },
      { "id": "box_4_2", "kind": "Wall", "position": { "x": 4, "y": 2 } },
      { "id": "box_3_2", "kind": "Wall", "position": { "x": 3, "y": 2 } },
      { "id": "box_0_2", "kind": "Wall", "position": { "x": 0, "y": 2 } },
      { "id": "box_2_2", "kind": "Wall", "position": { "x": 2, "y": 2 } },
      { "id": "box_1_2", "kind": "Wall", "position": { "x": 1, "y": 2 } },
      { "id": "box_1_1", "kind": ["Atom", "A"], "position": { "x": 1, "y": 1 } },
    ],
    "targets": [
      {
        "id": "target_4_1",
        "position": { "x": 4, "y": 1 },
        "requiredKind": ["Atom", "A"],
      },
    ],
  }
  let introduction_and : Json = {
    "id": 2,
    "name": "Axiom of Conjunction",
    "description": "Push Atom A into Atom B against the wall to form (A ∧ B).",
    "width": 5,
    "height": 4,
    "playerStart": { "x": 2, "y": 2 },
    "boxes": [
      { "id": "box_0_0", "kind": "Wall", "position": { "x": 0, "y": 0 } },
      { "id": "box_1_0", "kind": "Wall", "position": { "x": 1, "y": 0 } },
      { "id": "box_2_0", "kind": "Wall", "position": { "x": 2, "y": 0 } },
      { "id": "box_3_0", "kind": "Wall", "position": { "x": 3, "y": 0 } },
      { "id": "box_4_0", "kind": "Wall", "position": { "x": 4, "y": 0 } },
      { "id": "box_4_1", "kind": "Wall", "position": { "x": 4, "y": 1 } },
      { "id": "box_4_2", "kind": "Wall", "position": { "x": 4, "y": 2 } },
      { "id": "box_4_3", "kind": "Wall", "position": { "x": 4, "y": 3 } },
      { "id": "box_0_3", "kind": "Wall", "position": { "x": 0, "y": 3 } },
      { "id": "box_3_3", "kind": "Wall", "position": { "x": 3, "y": 3 } },
      { "id": "box_1_2", "kind": ["Atom", "A"], "position": { "x": 1, "y": 2 } },
      { "id": "box_2_1", "kind": ["Atom", "B"], "position": { "x": 2, "y": 1 } },
    ],
    "targets": [
      {
        "id": "target_3_1",
        "position": { "x": 3, "y": 1 },
        "requiredKind": ["And", ["Atom", "A"], ["Atom", "B"]],
      },
    ],
  }
  let implication_intro : Json = {
    "id": 3,
    "name": "Implication",
    "description": "Use the implication box to derive 'X' from 'A'.",
    "width": 5,
    "height": 5,
    "playerStart": { "x": 0, "y": 0 },
    "boxes": [
      {
        "id": "box_7",
        "kind": ["Implication", ["Atom", "A"], ["Atom", "X"]],
        "position": { "x": 1, "y": 2 },
      },
      { "id": "box_8", "kind": ["Atom", "A"], "position": { "x": 3, "y": 2 } },
      { "id": "box_9", "kind": "Wall", "position": { "x": 2, "y": 2 } },
      { "id": "box_11", "kind": "Wall", "position": { "x": 4, "y": 1 } },
    ],
    "targets": [
      {
        "id": "target_0",
        "position": { "x": 2, "y": 1 },
        "requiredKind": ["Atom", "X"],
      },
    ],
  }
  let composition : Json = {
    "id": 4,
    "name": "Composition",
    "description": "Implication can be composed!",
    "width": 6,
    "height": 5,
    "playerStart": { "x": 2, "y": 2 },
    "boxes": [
      { "id": "box_1", "kind": ["Atom", "A"], "position": { "x": 3, "y": 1 } },
      {
        "id": "box_2",
        "kind": ["Implication", ["Atom", "A"], ["Atom", "B"]],
        "position": { "x": 1, "y": 2 },
      },
      {
        "id": "box_3",
        "kind": ["Implication", ["Atom", "B"], ["Atom", "C"]],
        "position": { "x": 3, "y": 3 },
      },
      { "id": "box_22", "kind": "Wall", "position": { "x": 0, "y": 0 } },
      { "id": "box_24", "kind": "Wall", "position": { "x": 2, "y": 0 } },
      { "id": "box_28", "kind": "Wall", "position": { "x": 1, "y": 3 } },
      { "id": "box_31", "kind": "Wall", "position": { "x": 4, "y": 2 } },
      { "id": "box_33", "kind": "Wall", "position": { "x": 4, "y": 1 } },
      { "id": "box_37", "kind": "Wall", "position": { "x": 1, "y": 0 } },
      { "id": "box_38", "kind": "Wall", "position": { "x": 0, "y": 3 } },
      { "id": "box_40", "kind": "Wall", "position": { "x": 1, "y": 4 } },
    ],
    "targets": [
      {
        "id": "target_0",
        "position": { "x": 4, "y": 3 },
        "requiredKind": ["Atom", "C"],
      },
    ],
  }
  let maze : Json = {
    "id": 5,
    "name": "Maze",
    "description": "Order does matter",
    "width": 7,
    "height": 7,
    "playerStart": { "x": 5, "y": 3 },
    "boxes": [
      { "id": "box_1", "kind": "Wall", "position": { "x": 1, "y": 2 } },
      { "id": "box_2", "kind": "Wall", "position": { "x": 3, "y": 2 } },
      {
        "id": "box_3",
        "kind": [
          "Implication",
          ["Atom", "A"],
          [
            "Implication",
            ["Implication", ["Atom", "A"], ["Atom", "Y"]],
            ["Atom", "Z"],
          ],
        ],
        "position": { "x": 1, "y": 3 },
      },
      {
        "id": "box_4",
        "kind": ["Implication", ["Atom", "A"], ["Atom", "Y"]],
        "position": { "x": 2, "y": 3 },
      },
      { "id": "box_5", "kind": ["Atom", "A"], "position": { "x": 4, "y": 3 } },
      { "id": "box_6", "kind": "Wall", "position": { "x": 3, "y": 4 } },
      { "id": "box_16", "kind": "Wall", "position": { "x": 0, "y": 3 } },
      { "id": "box_19", "kind": "Wall", "position": { "x": 0, "y": 5 } },
      { "id": "box_21", "kind": "Wall", "position": { "x": 0, "y": 4 } },
      { "id": "box_24", "kind": "Wall", "position": { "x": 1, "y": 1 } },
      { "id": "box_25", "kind": ["Atom", "Z"], "position": { "x": 2, "y": 4 } },
      { "id": "box_26", "kind": "Wall", "position": { "x": 2, "y": 0 } },
      { "id": "box_27", "kind": "Wall", "position": { "x": 3, "y": 1 } },
      { "id": "box_29", "kind": "Wall", "position": { "x": 1, "y": 0 } },
      { "id": "box_30", "kind": "Wall", "position": { "x": 3, "y": 0 } },
      { "id": "box_31", "kind": "Wall", "position": { "x": 0, "y": 2 } },
      { "id": "box_35", "kind": "Wall", "position": { "x": 5, "y": 4 } },
      { "id": "box_37", "kind": "Wall", "position": { "x": 5, "y": 6 } },
      { "id": "box_38", "kind": "Wall", "position": { "x": 4, "y": 6 } },
      { "id": "box_39", "kind": "Wall", "position": { "x": 3, "y": 6 } },
      { "id": "box_42", "kind": "Wall", "position": { "x": 0, "y": 6 } },
      {
        "id": "box_45",
        "kind": ["Implication", ["Atom", "A"], ["Atom", "B"]],
        "position": { "x": 4, "y": 5 },
      },
      {
        "id": "box_46",
        "kind": ["Implication", ["Atom", "B"], ["Atom", "A"]],
        "position": { "x": 1, "y": 5 },
      },
      { "id": "box_48", "kind": "Wall", "position": { "x": 4, "y": 1 } },
      { "id": "box_49", "kind": "Wall", "position": { "x": 5, "y": 1 } },
      { "id": "box_51", "kind": "Wall", "position": { "x": 6, "y": 1 } },
      { "id": "box_52", "kind": "Wall", "position": { "x": 6, "y": 2 } },
    ],
    "targets": [
      {
        "id": "target_0",
        "position": { "x": 2, "y": 1 },
        "requiredKind": ["Atom", "Z"],
      },
    ],
  }
  let symmetry : Json = {
    "id": 6,
    "name": "Symmetry",
    "description": "And is not commutative by default.",
    "width": 8,
    "height": 7,
    "playerStart": { "x": 3, "y": 0 },
    "boxes": [
      { "id": "box_1", "kind": "Wall", "position": { "x": 0, "y": 2 } },
      { "id": "box_2", "kind": "Wall", "position": { "x": 1, "y": 2 } },
      { "id": "box_3", "kind": "Wall", "position": { "x": 2, "y": 2 } },
      { "id": "box_4", "kind": "Wall", "position": { "x": 4, "y": 2 } },
      { "id": "box_5", "kind": "Wall", "position": { "x": 5, "y": 2 } },
      { "id": "box_6", "kind": "Wall", "position": { "x": 6, "y": 2 } },
      { "id": "box_7", "kind": "Wall", "position": { "x": 7, "y": 2 } },
      { "id": "box_8", "kind": "Wall", "position": { "x": 4, "y": 4 } },
      { "id": "box_9", "kind": "Wall", "position": { "x": 4, "y": 3 } },
      { "id": "box_10", "kind": "Wall", "position": { "x": 2, "y": 3 } },
      { "id": "box_11", "kind": "Wall", "position": { "x": 2, "y": 4 } },
      { "id": "box_12", "kind": "Wall", "position": { "x": 2, "y": 5 } },
      { "id": "box_14", "kind": "Wall", "position": { "x": 4, "y": 5 } },
      { "id": "box_15", "kind": "Wall", "position": { "x": 3, "y": 6 } },
      { "id": "box_16", "kind": "Wall", "position": { "x": 2, "y": 6 } },
      { "id": "box_17", "kind": "Wall", "position": { "x": 4, "y": 6 } },
      { "id": "box_18", "kind": ["Atom", "A"], "position": { "x": 4, "y": 1 } },
      { "id": "box_19", "kind": ["Atom", "B"], "position": { "x": 1, "y": 1 } },
      { "id": "box_20", "kind": ["Atom", "C"], "position": { "x": 6, "y": 1 } },
      {
        "id": "box_21",
        "kind": [
          "Implication",
          ["Atom", "Z"],
          ["And", ["Atom", "A"], ["Atom", "B"]],
        ],
        "position": { "x": 2, "y": 1 },
      },
      {
        "id": "box_22",
        "kind": [
          "Implication",
          ["And", ["Atom", "C"], ["And", ["Atom", "B"], ["Atom", "A"]]],
          ["Atom", "Z"],
        ],
        "position": { "x": 5, "y": 1 },
      },
    ],
    "targets": [
      {
        "id": "target_0",
        "position": { "x": 3, "y": 5 },
        "requiredKind": ["And", ["Atom", "A"], ["Atom", "B"]],
      },
    ],
  }
  let elimination_and : Json = {
    "id": 7,
    "name": "Elimination And",
    "description": "Extract components from an 'A ∧ B' box.",
    "width": 6,
    "height": 6,
    "playerStart": { "x": 1, "y": 2 },
    "boxes": [
      { "id": "box_1", "kind": "Wall", "position": { "x": 0, "y": 0 } },
      { "id": "box_2", "kind": "Wall", "position": { "x": 1, "y": 0 } },
      { "id": "box_3", "kind": "Wall", "position": { "x": 2, "y": 0 } },
      { "id": "box_4", "kind": "Wall", "position": { "x": 3, "y": 0 } },
      { "id": "box_5", "kind": "Wall", "position": { "x": 4, "y": 0 } },
      { "id": "box_6", "kind": "Wall", "position": { "x": 5, "y": 0 } },
      { "id": "box_7", "kind": "Wall", "position": { "x": 5, "y": 1 } },
      { "id": "box_8", "kind": "Wall", "position": { "x": 5, "y": 2 } },
      { "id": "box_9", "kind": "Wall", "position": { "x": 5, "y": 4 } },
      { "id": "box_10", "kind": "Wall", "position": { "x": 5, "y": 3 } },
      { "id": "box_11", "kind": "Wall", "position": { "x": 5, "y": 5 } },
      { "id": "box_12", "kind": "Wall", "position": { "x": 4, "y": 5 } },
      { "id": "box_13", "kind": "Wall", "position": { "x": 3, "y": 5 } },
      { "id": "box_14", "kind": "Wall", "position": { "x": 2, "y": 5 } },
      { "id": "box_17", "kind": "Wall", "position": { "x": 0, "y": 4 } },
      { "id": "box_18", "kind": "Wall", "position": { "x": 0, "y": 3 } },
      { "id": "box_19", "kind": "Wall", "position": { "x": 0, "y": 2 } },
      { "id": "box_20", "kind": "Wall", "position": { "x": 0, "y": 1 } },
      { "id": "box_22", "kind": "Wall", "position": { "x": 3, "y": 2 } },
      {
        "id": "box_23",
        "kind": ["And", ["Atom", "A"], ["Atom", "B"]],
        "position": { "x": 2, "y": 2 },
      },
      { "id": "box_25", "kind": "Pi2", "position": { "x": 3, "y": 3 } },
      { "id": "box_26", "kind": "Pi1", "position": { "x": 2, "y": 1 } },
      { "id": "box_27", "kind": "Wall", "position": { "x": 1, "y": 4 } },
      { "id": "box_28", "kind": "Wall", "position": { "x": 2, "y": 4 } },
    ],
    "targets": [
      {
        "id": "target_0",
        "position": { "x": 4, "y": 1 },
        "requiredKind": ["Atom", "B"],
      },
    ],
  }
  let assoc : Json = {
    "id": 8,
    "name": "Associativity",
    "description": "Proposition as resource.",
    "width": 6,
    "height": 5,
    "playerStart": { "x": 2, "y": 1 },
    "boxes": [
      {
        "id": "box_2",
        "kind": ["And", ["And", ["Atom", "A"], ["Atom", "B"]], ["Atom", "C"]],
        "position": { "x": 2, "y": 2 },
      },
      { "id": "box_3", "kind": "Pi1", "position": { "x": 1, "y": 3 } },
      { "id": "box_4", "kind": "Pi2", "position": { "x": 3, "y": 3 } },
      { "id": "box_7", "kind": ["Atom", "C"], "position": { "x": 3, "y": 0 } },
      {
        "id": "box_8",
        "kind": ["And", ["And", ["Atom", "A"], ["Atom", "C"]], ["Atom", "B"]],
        "position": { "x": 1, "y": 0 },
      },
      { "id": "box_9", "kind": "Pi1", "position": { "x": 1, "y": 1 } },
      { "id": "box_14", "kind": "Wall", "position": { "x": 5, "y": 3 } },
      { "id": "box_15", "kind": "Wall", "position": { "x": 0, "y": 3 } },
      { "id": "box_16", "kind": "Wall", "position": { "x": 5, "y": 0 } },
      { "id": "box_17", "kind": "Wall", "position": { "x": 5, "y": 1 } },
      { "id": "box_18", "kind": "Wall", "position": { "x": 5, "y": 2 } },
      { "id": "box_19", "kind": "Wall", "position": { "x": 5, "y": 4 } },
      { "id": "box_20", "kind": "Wall", "position": { "x": 0, "y": 4 } },
      { "id": "box_22", "kind": "Wall", "position": { "x": 4, "y": 1 } },
    ],
    "targets": [
      {
        "id": "target_0",
        "position": { "x": 4, "y": 0 },
        "requiredKind": [
          "And",
          ["Atom", "A"],
          ["And", ["Atom", "B"], ["Atom", "C"]],
        ],
      },
    ],
  }
  let introduction_neg : Json = {
    "id": 9,
    "name": "Introduction Negation",
    "description": "¬ box can be combined with other box.",
    "width": 4,
    "height": 4,
    "playerStart": { "x": 2, "y": 3 },
    "boxes": [
      {
        "id": "box_1",
        "kind": ["Neg", ["Atom", "?"]],
        "position": { "x": 1, "y": 1 },
      },
      { "id": "box_2", "kind": ["Atom", "A"], "position": { "x": 0, "y": 2 } },
      { "id": "box_3", "kind": ["Atom", "B"], "position": { "x": 2, "y": 2 } },
      { "id": "box_10", "kind": "Wall", "position": { "x": 1, "y": 0 } },
      { "id": "box_11", "kind": "Wall", "position": { "x": 0, "y": 0 } },
      { "id": "box_12", "kind": ["Atom", "A"], "position": { "x": 2, "y": 1 } },
      { "id": "box_3_0", "kind": "Wall", "position": { "x": 3, "y": 0 } },
      { "id": "box_3_1", "kind": "Wall", "position": { "x": 3, "y": 1 } },
    ],
    "targets": [
      {
        "id": "target_0",
        "position": { "x": 0, "y": 1 },
        "requiredKind": ["Neg", ["Atom", "A"]],
      },
    ],
  }
  levels.push(construct_level(axiom))
  levels.push(construct_level(introduction_and))
  levels.push(construct_level(implication_intro))
  levels.push(construct_level(composition))
  levels.push(construct_level(maze))
  levels.push(construct_level(symmetry))
  levels.push(construct_level(elimination_and))
  levels.push(construct_level(assoc))
  levels.push(construct_level(introduction_neg))
}

///|
pub fn get_levels() -> Array[Level] {
  if levels.length() == 0 {
    initial_level()
  }
  levels
}

///|
pub fn dispatch(
  model : GameModel,
  setModel : ((GameModel) -> GameModel) -> Unit,
  userInput : String,
) -> Direction? {
  match userInput {
    k if key_to_direction(k) is Some(dir) => Some(dir)
    "z" | "Z" => {
      setModel(undo)
      None
    }
    "r" | "R" => {
      let current_level = levels.search_by(l => l.id == model.snapshot.levelId)
      match current_level {
        None => None
        Some(idx) => {
          setModel(_ => reset_level(levels[idx]))
          None
        }
      }
    }
    _ => None
  }
}
