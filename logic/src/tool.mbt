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
pub struct BoardProjection {
  levelId : Int
  width : Int
  height : Int
  player : Position
  boxes : Array[Box]
  targets : Array[Target]
  moveCount : Int
  isSolved : Bool
}

///|
pub struct ReplayProjection {
  liveLevelId : Int
  liveMoveCount : Int
  liveIsSolved : Bool
  displayModel : GameModel
  displayMoveCount : Int
  isHistoryView : Bool
}

///|
pub struct BackupProjection {
  timestamp : Int
  width : Int
  height : Int
  player : Position
  moveCount : Int
  termPositions : Array[Position]
}

///|
fn snapshot_targets(snapshot : Snapshot) -> Array[Target] {
  let targets = []
  for i in 0..<snapshot.targets.length() {
    targets.push(snapshot.targets[i])
  }
  targets
}

///|
fn project_level(level : Level) -> BoardProjection {
  {
    levelId: level.id,
    width: level.width,
    height: level.height,
    player: level.playerStart,
    boxes: level.boxes,
    targets: level.targets,
    moveCount: 0,
    isSolved: false,
  }
}

///|
pub fn project_board(model : GameModel) -> BoardProjection {
  let snapshot = model.snapshot
  {
    levelId: snapshot.levelId,
    width: snapshot.width,
    height: snapshot.height,
    player: snapshot.player,
    boxes: snapshot.boxes,
    targets: snapshot_targets(snapshot),
    moveCount: snapshot.moveCount,
    isSolved: snapshot.isSolved,
  }
}

///|
pub fn board_projection_level_id(proj : BoardProjection) -> Int {
  proj.levelId
}

///|
pub fn board_projection_width(proj : BoardProjection) -> Int {
  proj.width
}

///|
pub fn board_projection_height(proj : BoardProjection) -> Int {
  proj.height
}

///|
pub fn board_projection_player(proj : BoardProjection) -> Position {
  proj.player
}

///|
pub fn board_projection_boxes(proj : BoardProjection) -> Array[Box] {
  proj.boxes
}

///|
pub fn board_projection_targets(proj : BoardProjection) -> Array[Target] {
  proj.targets
}

///|
pub fn board_projection_move_count(proj : BoardProjection) -> Int {
  proj.moveCount
}

///|
pub fn board_projection_is_solved(proj : BoardProjection) -> Bool {
  proj.isSolved
}

///|
pub fn project_replay(
  model : GameModel,
  history_index : Int,
) -> ReplayProjection {
  let live_level_id = model.snapshot.levelId
  let live_move_count = model.snapshot.moveCount
  let live_is_solved = model.snapshot.isSolved
  let is_history_view = history_index >= 0 && history_index < live_move_count
  let display_model = if is_history_view {
    index_history(model, history_index)
  } else {
    model
  }
  {
    liveLevelId: live_level_id,
    liveMoveCount: live_move_count,
    liveIsSolved: live_is_solved,
    displayModel: display_model,
    displayMoveCount: if is_history_view {
      history_index
    } else {
      live_move_count
    },
    isHistoryView: is_history_view,
  }
}

///|
pub fn replay_projection_live_level_id(proj : ReplayProjection) -> Int {
  proj.liveLevelId
}

///|
pub fn replay_projection_live_move_count(proj : ReplayProjection) -> Int {
  proj.liveMoveCount
}

///|
pub fn replay_projection_live_is_solved(proj : ReplayProjection) -> Bool {
  proj.liveIsSolved
}

///|
pub fn replay_projection_display_model(proj : ReplayProjection) -> GameModel {
  proj.displayModel
}

///|
pub fn replay_projection_display_move_count(proj : ReplayProjection) -> Int {
  proj.displayMoveCount
}

///|
pub fn replay_projection_is_history_view(proj : ReplayProjection) -> Bool {
  proj.isHistoryView
}

///|
fn backup_term_positions(backup : Backup) -> Array[Position] {
  backup.model.boxes
  .filter(box => {
    match box.kind {
      Wall => false
      _ => true
    }
  })
  .map(box => box.position)
}

///|
pub fn project_backups(model : GameModel) -> Array[BackupProjection] {
  let views = []
  for backup in model.backups.to_array().rev() {
    views.push({
      timestamp: backup.timestamp,
      width: backup.model.width,
      height: backup.model.height,
      player: backup.model.player,
      moveCount: backup.model.moveCount,
      termPositions: backup_term_positions(backup),
    })
  }
  views
}

///|
pub fn backup_projection_timestamp(proj : BackupProjection) -> Int {
  proj.timestamp
}

///|
pub fn backup_projection_width(proj : BackupProjection) -> Int {
  proj.width
}

///|
pub fn backup_projection_height(proj : BackupProjection) -> Int {
  proj.height
}

///|
pub fn backup_projection_player(proj : BackupProjection) -> Position {
  proj.player
}

///|
pub fn backup_projection_move_count(proj : BackupProjection) -> Int {
  proj.moveCount
}

///|
pub fn backup_projection_term_positions(
  proj : BackupProjection,
) -> Array[Position] {
  proj.termPositions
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
