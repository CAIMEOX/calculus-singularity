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
fn snapshot_parent_portal(
  snapshot : Snapshot,
  child_space : Int32,
) -> SpacePortal? {
  for portal in snapshot.portals {
    if portal.childSpace == child_space &&
      find_box_in_space_by_id(snapshot, portal.parentSpace, portal.hostBoxId)
      is Some(host) {
      return Some(portal_at(portal, host.position))
    }
  }
  for parent_space in 0..<snapshot.spaces.length() {
    for box in snapshot.spaces[parent_space].boxes {
      if box.kind is SpaceBox(index) && index == child_space {
        return Some({
          id: portal_id(parent_space, box.id),
          childSpace: child_space,
          parentSpace: parent_space,
          hostBoxId: box.id,
          hostPosition: box.position,
        })
      }
    }
  }
  None
}

///|
/// The portals that contain the player's room, starting with its immediate parent.
pub fn model_view_parent_portals(
  model : GameModel,
  limit : Int32,
) -> Array[SpacePortal] {
  let snapshot = model.snapshot
  let parents = []
  let mut space = model_player_space(model)
  let mut trail = snapshot.playerLoc.viewTrail
  for _ in 0..<limit {
    let traversed = match trail {
      More(step, tail~) if step.entering => {
        trail = tail
        match find_portal(snapshot.portals, step.portalId) {
          Some(portal) if portal.childSpace == space =>
            find_box_in_space_by_id(
              snapshot,
              portal.parentSpace,
              portal.hostBoxId,
            ).map(host => portal_at(portal, host.position))
          _ => None
        }
      }
      _ => None
    }
    let parent = match traversed {
      Some(_) => traversed
      None => {
        trail = List([])
        snapshot_parent_portal(snapshot, space)
      }
    }
    guard parent is Some(parent) else { break }
    parents.push(parent)
    space = parent.parentSpace
  }
  parents
}

///|
pub fn model_parent_space(model : GameModel, child_space : Int32) -> Int32? {
  if child_space == model_player_space(model) {
    model_view_parent_portals(model, 1).get(0).map(portal => portal.parentSpace)
  } else {
    snapshot_parent_portal(model.snapshot, child_space).map(portal => {
      portal.parentSpace
    })
  }
}

///|
pub fn model_player_host_position(model : GameModel) -> Position? {
  model_view_parent_portals(model, 1).get(0).map(portal => portal.hostPosition)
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
    abstractions?=template.abstractions,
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
