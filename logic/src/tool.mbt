///|
pub(all) enum Tool {
  WallTool = 0
  Player
  Target
  Box
  Eraser
} derive(Eq)

///|
pub fn kind_name(kind : Kind) -> String {
  match kind {
    Kind::Atom(a) => a
    _ => ""
  }
}

///|
pub fn kind_left(kind : Kind) -> Kind {
  match kind {
    Implication(l, _) => l
    And(l, _) => l
    x => x
  }
}

///|
pub fn kind_right(kind : Kind) -> Kind {
  match kind {
    Implication(_, r) => r
    And(_, r) => r
    x => x
  }
}

///|
pub fn kind_inner(kind : Kind) -> Kind {
  match kind {
    Neg(k) => k
    x => x
  }
}

///|
pub fn list_to_array(lst : List[Direction]) -> Array[Direction] {
  lst.to_array()
}

///|
pub fn model_level_id(model : GameModel) -> Int {
  model.snapshot.levelId
}

///|
pub fn model_width(model : GameModel) -> Int {
  model.snapshot.width
}

///|
pub fn model_height(model : GameModel) -> Int {
  model.snapshot.height
}

///|
pub fn model_player(model : GameModel) -> Position {
  model.snapshot.player
}

///|
pub fn model_move_count(model : GameModel) -> Int {
  model.snapshot.moveCount
}

///|
pub fn model_is_solved(model : GameModel) -> Bool {
  model.snapshot.isSolved
}

///|
pub fn model_boxes(model : GameModel) -> Array[Box] {
  model.snapshot.boxes
}

///|
pub fn model_targets(model : GameModel) -> Array[Target] {
  let targets = []
  for i in 0..<model.snapshot.targets.length() {
    targets.push(model.snapshot.targets[i])
  }
  targets
}

///|
pub fn model_input_history(model : GameModel) -> Array[Direction] {
  list_to_array(model.snapshot.inputHistory)
}

///|
pub fn model_has_undo(model : GameModel) -> Bool {
  model.history.length() > 0
}

///|
pub fn model_backup_count(model : GameModel) -> Int {
  model.backups.length()
}

///|
pub fn rev_backup(model : GameModel) -> Array[Backup] {
  model.backups.to_array().rev()
}

///|
pub fn backup_timestamp(backup : Backup) -> Int {
  backup.timestamp
}

///|
pub fn backup_width(backup : Backup) -> Int {
  backup.model.width
}

///|
pub fn backup_height(backup : Backup) -> Int {
  backup.model.height
}

///|
pub fn backup_player(backup : Backup) -> Position {
  backup.model.player
}

///|
pub fn backup_move_count(backup : Backup) -> Int {
  backup.model.moveCount
}

///|
pub fn backup_boxes(backup : Backup) -> Array[Box] {
  backup.model.boxes
}

///|
pub fn index_history(model : GameModel, index : Int) -> GameModel {
  let snapshot = model.history.unsafe_nth(model.history.length() - index - 1)
  {
    snapshot: { ..snapshot, inputHistory: empty() },
    history: empty(),
    backups: empty(),
  }
}
