///|
#derive(Eq)
pub(all) enum Tool {
  WallTool = 0
  Player
  Target
  Box
  Eraser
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
fn space_snapshot_targets(space : SpaceSnapshot) -> Array[Target] {
  let targets = []
  for i in 0..<space.targets.length() {
    targets.push(space.targets[i])
  }
  targets
}

///|
pub fn model_level_id(model : GameModel) -> Int32 {
  model.snapshot.levelId
}

///|
pub fn model_width(model : GameModel) -> Int32 {
  model.snapshot.width
}

///|
pub fn model_height(model : GameModel) -> Int32 {
  model.snapshot.height
}

///|
pub fn model_player(model : GameModel) -> Position {
  model.snapshot.player
}

///|
pub fn model_player_space(model : GameModel) -> Int32 {
  snapshot_active_space_id(model.snapshot)
}

///|
pub fn model_player_nesting_depth(model : GameModel) -> Int32 {
  model.snapshot.playerLoc.viewTrail.length()
}

///|
pub fn model_space(model : GameModel, space_id : Int32) -> Space? {
  if space_id >= 0 && space_id < model.snapshot.spaces.length() {
    let space = model.snapshot.spaces[space_id]
    Some({
      width: space.width,
      height: space.height,
      openings: space.openings,
      boxes: space.boxes.copy(),
      targets: space_snapshot_targets(space),
    })
  } else {
    None
  }
}

///|
pub fn model_space_player(model : GameModel, space_id : Int32) -> Position? {
  if model_player_space(model) == space_id {
    Some(model.snapshot.playerLoc.pos)
  } else {
    None
  }
}

///|
fn portal_host_position(snapshot : Snapshot, portal : PortalSpec) -> Position? {
  for box in snapshot.spaces[portal.parentSpace].boxes {
    if box.id == portal.hostBoxId {
      return Some(box.position)
    }
  }
  None
}

///|
pub fn model_parent_space(model : GameModel, child_space : Int32) -> Int32? {
  if child_space == model_player_space(model) &&
    model.snapshot.playerLoc.viewTrail.length() > 0 {
    let portal_id = model.snapshot.playerLoc.viewTrail[model.snapshot.playerLoc.viewTrail.length() -
      1]
    match find_portal(model.snapshot.portals, portal_id) {
      Some(portal) if child_space == portal.childSpace =>
        return Some(portal.parentSpace)
      _ => ()
    }
  }
  for portal in model.snapshot.portals {
    if portal.childSpace == child_space {
      return Some(portal.parentSpace)
    }
  }
  for parent_space in 0..<model.snapshot.spaces.length() {
    for box in model.snapshot.spaces[parent_space].boxes {
      match box.kind {
        SpaceBox(index) if index == child_space => return Some(parent_space)
        _ => ()
      }
    }
  }
  None
}

///|
pub fn model_player_host_position(model : GameModel) -> Position? {
  if model.snapshot.playerLoc.viewTrail.length() == 0 {
    let current_space = model_player_space(model)
    for portal in model.snapshot.portals {
      if portal.childSpace == current_space {
        match portal_host_position(model.snapshot, portal) {
          Some(pos) => return Some(pos)
          None => ()
        }
      }
    }
    None
  } else {
    let portal_id = model.snapshot.playerLoc.viewTrail[model.snapshot.playerLoc.viewTrail.length() -
      1]
    match find_portal(model.snapshot.portals, portal_id) {
      Some(portal) if model_player_space(model) == portal.childSpace =>
        match portal_host_position(model.snapshot, portal) {
          Some(pos) => return Some(pos)
          None => ()
        }
      _ => ()
    }
    None
  }
}

///|
pub fn model_space_view(model : GameModel, space_id : Int32) -> GameModel? {
  if space_id >= 0 && space_id < model.snapshot.spaces.length() {
    let space = model.snapshot.spaces[space_id]
    Some({
      ..model,
      snapshot: {
        ..model.snapshot,
        width: space.width,
        height: space.height,
        player: match model_space_player(model, space_id) {
          Some(pos) => pos
          None => { x: 0, y: 0, }
        },
        boxes: space.boxes,
        targets: space.targets,
      },
    })
  } else {
    None
  }
}

///|
pub fn model_box_space(model : GameModel, box_id : String) -> Int32? {
  for space_id in 0..<model.snapshot.spaces.length() {
    for box in model.snapshot.spaces[space_id].boxes {
      if box.id == box_id {
        return Some(space_id)
      }
    }
  }
  None
}

///|
pub fn model_move_count(model : GameModel) -> Int32 {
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
pub fn model_to_level(model : GameModel, template : Level) -> Level {
  let spaces : Array[Space] = model.snapshot.spaces.map(space => {
    width: space.width,
    height: space.height,
    openings: space.openings,
    boxes: space.boxes.copy(),
    targets: space_snapshot_targets(space),
  })
  make_space_level(
    template.id,
    template.name,
    template.description,
    template.rootSpace,
    { space: model_player_space(model), pos: model.snapshot.playerLoc.pos, },
    spaces,
  )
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
pub fn backup_timestamp(backup : Backup) -> Int32 {
  backup.timestamp
}

///|
pub fn backup_width(backup : Backup) -> Int32 {
  backup.model.width
}

///|
pub fn backup_height(backup : Backup) -> Int32 {
  backup.model.height
}

///|
pub fn backup_move_count(backup : Backup) -> Int32 {
  backup.model.moveCount
}

///|
pub fn index_history(model : GameModel, index : Int32) -> GameModel {
  let snapshot = model.history.unsafe_nth(model.history.length() - index - 1)
  {
    snapshot: { ..snapshot, inputHistory: List([]), },
    history: List([]),
    backups: List([]),
  }
}
