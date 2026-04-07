///|
pub(all) enum Tool {
  WallTool = 0
  Player
  Target
  Box
  Eraser
} derive(Eq)

///|
fn snapshot_targets(snapshot : Snapshot) -> Array[Target] {
  let targets = []
  for i in 0..<snapshot.targets.length() {
    targets.push(snapshot.targets[i])
  }
  targets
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
  snapshot_targets(model.snapshot)
}

///|
pub fn model_input_history(model : GameModel) -> Array[Direction] {
  model.snapshot.inputHistory.to_array()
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
pub fn backup_move_count(backup : Backup) -> Int {
  backup.model.moveCount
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
