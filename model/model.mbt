///|
using @list {type List, empty, cons}

///|
struct GameModel {
  snapshot : Snapshot
  history : List[Snapshot]
  backups : List[Backup]
}

///|
struct Backup {
  timestamp : Int
  model : Snapshot
} derive(Eq)

///|
pub(all) struct Level {
  id : Int
  name : String
  description : String
  width : Int
  height : Int
  playerStart : Position
  rootSpace : Int
  playerStartLoc : LocatedPosition
  boxes : Array[Box]
  targets : Array[Target]
  spaces : Array[Space]
} derive(Eq, ToJson, @json.FromJson)

///|
struct Snapshot {
  levelId : Int
  rootSpace : Int
  width : Int
  height : Int
  player : Position
  playerLoc : LocatedPosition
  inputHistory : @list.List[Direction]
  boxes : Array[Box]
  targets : FixedArray[Target]
  spaces : Array[SpaceSnapshot]
  moveCount : Int
  isSolved : Bool
} derive(Eq)

///|
pub(all) struct Target {
  id : String
  position : Position
  requiredKind : EntityKind?
} derive(Eq, ToJson, @json.FromJson)

///|
struct SpaceSnapshot {
  width : Int
  height : Int
  openings : SpaceOpenings
  boxes : Array[Box]
  targets : FixedArray[Target]
} derive(Eq)

///|
fn Snapshot::copy(self : Snapshot) -> Snapshot {
  {
    ..self,
    boxes: self.boxes.copy(),
    spaces: self.spaces.map(space => { ..space, boxes: space.boxes.copy() }),
  }
}

///|
fn Position::get_next_pos(pos : Position, dir : Direction) -> Position {
  match dir {
    Direction::Up => { x: pos.x, y: pos.y - 1 }
    Direction::Down => { x: pos.x, y: pos.y + 1 }
    Direction::Left => { x: pos.x - 1, y: pos.y }
    Direction::Right => { x: pos.x + 1, y: pos.y }
  }
}

///|
priv struct LocatedBox {
  space : Int
  box : Box
}

///|
priv struct HostRef {
  parentSpace : Int
  hostBox : Box
}

///|
priv enum ScanResult {
  Empty(LocatedPosition, Array[LocatedBox])
  Blocked(Array[LocatedBox])
}

///|
fn snapshot_active_space_id(snapshot : Snapshot) -> Int {
  let player_space = snapshot.playerLoc.space
  if player_space >= 0 && player_space < snapshot.spaces.length() {
    player_space
  } else {
    snapshot.rootSpace
  }
}

///|
fn snapshot_active_space(snapshot : Snapshot) -> SpaceSnapshot {
  snapshot.spaces[snapshot_active_space_id(snapshot)]
}

///|
fn snapshot_sync_active_space(snapshot : Snapshot) -> Snapshot {
  let active_space = snapshot_active_space(snapshot)
  {
    ..snapshot,
    width: active_space.width,
    height: active_space.height,
    player: snapshot.playerLoc.pos,
    boxes: active_space.boxes,
    targets: active_space.targets,
  }
}

///|
fn snapshot_space(snapshot : Snapshot, space_id : Int) -> SpaceSnapshot {
  snapshot.spaces[space_id]
}

///|
fn snapshot_space_in_bounds(
  snapshot : Snapshot,
  space_id : Int,
  pos : Position,
) -> Bool {
  let space = snapshot_space(snapshot, space_id)
  pos.x >= 0 && pos.y >= 0 && pos.x < space.width && pos.y < space.height
}

///|
fn snapshot_space_cell_index(space : SpaceSnapshot, pos : Position) -> Int {
  pos.y * space.width + pos.x
}

///|
fn snapshot_space_box_lookup(snapshot : Snapshot, space_id : Int) -> Array[Int] {
  let space = snapshot_space(snapshot, space_id)
  let lookup = Array::make(space.width * space.height, -1)
  space.boxes.eachi((index, box) => {
    lookup.set(snapshot_space_cell_index(space, box.position), index)
  })
  lookup
}

///|
fn snapshot_get_box(
  snapshot : Snapshot,
  space_id : Int,
  box_lookup : Array[Int],
  pos : Position,
) -> Box? {
  let space = snapshot_space(snapshot, space_id)
  let index = box_lookup[snapshot_space_cell_index(space, pos)]
  if index >= 0 {
    Some(space.boxes[index])
  } else {
    None
  }
}

///|
fn find_host_ref(snapshot : Snapshot, child_space : Int) -> HostRef? {
  for parent_space in 0..<snapshot.spaces.length() {
    for box in snapshot.spaces[parent_space].boxes {
      match box.kind {
        SpaceBox(index) if index == child_space =>
          return Some({ parentSpace: parent_space, hostBox: box })
        _ => ()
      }
    }
  }
  None
}

///|
fn entry_position_for_space(
  snapshot : Snapshot,
  space_id : Int,
  dir : Direction,
) -> Position? {
  let space = snapshot_space(snapshot, space_id)
  match dir {
    Up =>
      match space.openings.bottom {
        Some(x) if x >= 0 && x < space.width => Some({ x, y: space.height - 1 })
        _ => None
      }
    Down =>
      match space.openings.top {
        Some(x) if x >= 0 && x < space.width => Some({ x, y: 0 })
        _ => None
      }
    Left =>
      match space.openings.right {
        Some(y) if y >= 0 && y < space.height => Some({ x: space.width - 1, y })
        _ => None
      }
    Right =>
      match space.openings.left {
        Some(y) if y >= 0 && y < space.height => Some({ x: 0, y })
        _ => None
      }
  }
}

///|
fn exit_target_location(
  snapshot : Snapshot,
  from : LocatedPosition,
  dir : Direction,
) -> LocatedPosition? {
  let space = snapshot_space(snapshot, from.space)
  let can_exit = match dir {
    Up =>
      from.pos.y == 0 &&
      (match space.openings.top {
        Some(x) => x == from.pos.x
        None => false
      })
    Down =>
      from.pos.y == space.height - 1 &&
      (match space.openings.bottom {
        Some(x) => x == from.pos.x
        None => false
      })
    Left =>
      from.pos.x == 0 &&
      (match space.openings.left {
        Some(y) => y == from.pos.y
        None => false
      })
    Right =>
      from.pos.x == space.width - 1 &&
      (match space.openings.right {
        Some(y) => y == from.pos.y
        None => false
      })
  }
  guard can_exit else { return None }
  match find_host_ref(snapshot, from.space) {
    Some(host) => {
      let target = host.hostBox.position.get_next_pos(dir)
      if snapshot_space_in_bounds(snapshot, host.parentSpace, target) {
        Some({ space: host.parentSpace, pos: target })
      } else {
        None
      }
    }
    None => None
  }
}

///|
fn next_step_location(
  snapshot : Snapshot,
  from : LocatedPosition,
  dir : Direction,
) -> LocatedPosition? {
  let next_pos = from.pos.get_next_pos(dir)
  if snapshot_space_in_bounds(snapshot, from.space, next_pos) {
    Some({ space: from.space, pos: next_pos })
  } else {
    exit_target_location(snapshot, from, dir)
  }
}

///|
fn scan_target(
  snapshot : Snapshot,
  target_loc : LocatedPosition?,
  dir : Direction,
  visited : Map[String, Bool],
) -> ScanResult {
  guard target_loc is Some(cursor) else { return Blocked([]) }
  let next_visited = visited.copy()
  let key = "\{cursor.space}:\{cursor.pos.x}:\{cursor.pos.y}"
  if next_visited.get(key) is Some(_) {
    Blocked([])
  } else {
    next_visited[key] = true
    let lookup = snapshot_space_box_lookup(snapshot, cursor.space)
    match snapshot_get_box(snapshot, cursor.space, lookup, cursor.pos) {
      Some({ kind: Wall, .. }) => Blocked([])
      Some(box) =>
        match
          scan_target(
            snapshot,
            next_step_location(snapshot, cursor, dir),
            dir,
            next_visited,
          ) {
          Empty(empty_loc, chain) => {
            let next_chain : Array[LocatedBox] = [{ space: cursor.space, box }]
            for item in chain {
              next_chain.push(item)
            }
            Empty(empty_loc, next_chain)
          }
          Blocked(chain) => {
            let next_chain : Array[LocatedBox] = [{ space: cursor.space, box }]
            for item in chain {
              next_chain.push(item)
            }
            Blocked(next_chain)
          }
        }
      None => Empty(cursor, [])
    }
  }
}

///|
fn scan_forward(
  snapshot : Snapshot,
  start : LocatedPosition,
  dir : Direction,
) -> ScanResult {
  scan_target(snapshot, next_step_location(snapshot, start, dir), dir, {})
}

///|
fn scan_into_space(
  snapshot : Snapshot,
  child_space : Int,
  dir : Direction,
) -> ScanResult {
  scan_target(
    snapshot,
    entry_position_for_space(snapshot, child_space, dir).map(pos => {
      space: child_space,
      pos,
    }),
    dir,
    {},
  )
}

///|
pub fn compose_entities(
  pusher : EntityKind,
  pushee : EntityKind,
) -> EntityKind? {
  match (pusher, pushee) {
    (Token(Pi1), Term(And(left, _))) | (Term(And(left, _)), Token(Pi1)) =>
      Some(Term(left))
    (Token(Pi2), Term(And(_, right))) | (Term(And(_, right)), Token(Pi2)) =>
      Some(Term(right))
    (Term(Implication(left, right)), Term(formula)) if left == formula =>
      Some(Term(right))
    (Term(formula), Term(Implication(left, right))) if left == formula =>
      Some(Term(right))
    (Term(Implication(source, middle)), Term(Implication(target, result))) if middle ==
      target => Some(Term(Implication(source, result)))
    (Term(Or(Atom("?"), right)), Term(formula))
    | (Term(formula), Term(Or(Atom("?"), right))) =>
      Some(Term(Or(formula, right)))
    (Term(Or(left, Atom("?"))), Term(formula))
    | (Term(formula), Term(Or(left, Atom("?")))) =>
      Some(Term(Or(left, formula)))
    (Term(Implication(left_a, result_a)), Term(Implication(left_b, result_b))) if result_a ==
      result_b => Some(Term(Implication(Or(left_a, left_b), result_a)))
    (Wall, _) | (_, Wall) => None
    (Term(Neg(Atom("?"))), Term(formula))
    | (Term(formula), Term(Neg(Atom("?")))) => Some(Term(Neg(formula)))
    (Term(left), Term(right)) => Some(Term(And(left, right)))
    _ => None
  }
}

///|
pub fn reset_level(level : Level) -> GameModel {
  let spaces : Array[SpaceSnapshot] = level.spaces.map(space => {
    width: space.width,
    height: space.height,
    openings: space.openings,
    boxes: space.boxes.copy(),
    targets: FixedArray::from_array(space.targets),
  })
  let snapshot = snapshot_sync_active_space({
    levelId: level.id,
    rootSpace: level.rootSpace,
    width: 0,
    height: 0,
    player: level.playerStartLoc.pos,
    playerLoc: level.playerStartLoc,
    boxes: [],
    targets: FixedArray::from_array([]),
    spaces,
    moveCount: 0,
    isSolved: false,
    inputHistory: empty(),
  })
  { snapshot, history: empty(), backups: empty() }
}

///|
pub fn undo(model : GameModel) -> GameModel {
  guard model.history is More(snapshot, tail=history) else { model }
  { snapshot, backups: model.backups, history }
}

///|
pub fn create_backup(model : GameModel, timestamp : Int) -> GameModel {
  {
    snapshot: model.snapshot,
    history: empty(),
    backups: cons({ timestamp, model: model.snapshot.copy() }, model.backups),
  }
}

///|
pub fn restore_backup(model : GameModel, id : Int) -> GameModel {
  let backup = model.backups.find(b => b.timestamp == id)
  guard backup is Some(b) else { model }
  { snapshot: b.model, history: empty(), backups: model.backups }
}

///|
pub fn jump_to_history(model : GameModel, id : Int) -> GameModel {
  let mvc = model.snapshot.moveCount
  guard id < mvc else { model }
  let id = if id < 0 { mvc - 1 } else { mvc - id - 1 }
  let snapshot = model.history.unsafe_nth(id)
  let restoreHistory = model.history.drop(id)
  { snapshot, history: restoreHistory, backups: model.backups }
}

///|
fn GameModel::check_win_condition(model : GameModel) -> GameModel {
  let mut solved = true
  for space_id in 0..<model.snapshot.spaces.length() {
    let space = model.snapshot.spaces[space_id]
    let lookup = snapshot_space_box_lookup(model.snapshot, space_id)
    for i in 0..<space.targets.length() {
      let target = space.targets[i]
      let box_at_target = snapshot_get_box(
        model.snapshot,
        space_id,
        lookup,
        target.position,
      )
      let target_satisfied = match (box_at_target, target.requiredKind) {
        (Some(b), Some(req_kind)) => b.kind == req_kind
        (Some(_), None) => true
        _ => false
      }
      if target_satisfied {
        ()
      } else {
        solved = false
      }
    }
  }
  { ..model, snapshot: { ..model.snapshot, isSolved: solved } }
}

///|
fn snapshot_move_box_chain(
  snapshot : Snapshot,
  chain : Array[LocatedBox],
  empty_loc : LocatedPosition,
) -> Snapshot {
  let moved = snapshot_move_chain_only(snapshot, chain, empty_loc)
  let player_loc = if chain.length() == 0 {
    empty_loc
  } else {
    { space: chain[0].space, pos: chain[0].box.position }
  }
  snapshot_sync_active_space({ ..moved, playerLoc: player_loc })
}

///|
fn snapshot_move_chain_only(
  snapshot : Snapshot,
  chain : Array[LocatedBox],
  empty_loc : LocatedPosition,
) -> Snapshot {
  guard chain.length() > 0 else { return snapshot }
  let spaces = snapshot.spaces.map(space => {
    ..space,
    boxes: space.boxes.copy(),
  })
  let mut index = chain.length() - 1
  while index >= 0 {
    let current = chain[index]
    let destination = if index + 1 < chain.length() {
      { space: chain[index + 1].space, pos: chain[index + 1].box.position }
    } else {
      empty_loc
    }
    spaces.set(current.space, {
      ..spaces[current.space],
      boxes: spaces[current.space].boxes.filter(box => box.id != current.box.id),
    })
    let moved_box = { ..current.box, position: destination.pos }
    let destination_boxes = spaces[destination.space].boxes.copy()
    destination_boxes.push(moved_box)
    spaces.set(destination.space, {
      ..spaces[destination.space],
      boxes: destination_boxes,
    })
    index -= 1
  }
  { ..snapshot, spaces, }
}

///|
fn snapshot_remove_located_box(
  snapshot : Snapshot,
  target : LocatedBox,
) -> Snapshot {
  let spaces = snapshot.spaces.map(space => {
    ..space,
    boxes: space.boxes.copy(),
  })
  spaces.set(target.space, {
    ..spaces[target.space],
    boxes: spaces[target.space].boxes.filter(box => box.id != target.box.id),
  })
  { ..snapshot, spaces, }
}

///|
fn snapshot_insert_box(
  snapshot : Snapshot,
  space_id : Int,
  box : Box,
) -> Snapshot {
  let spaces = snapshot.spaces.map(space => {
    ..space,
    boxes: space.boxes.copy(),
  })
  let boxes = spaces[space_id].boxes.copy()
  boxes.push(box)
  spaces.set(space_id, { ..spaces[space_id], boxes, })
  { ..snapshot, spaces, }
}

///|
fn snapshot_with_player(
  snapshot : Snapshot,
  player_loc : LocatedPosition,
) -> Snapshot {
  snapshot_sync_active_space({ ..snapshot, playerLoc: player_loc })
}

///|
fn entry_actor_location(
  chain : Array[LocatedBox],
  empty_loc : LocatedPosition,
) -> LocatedPosition {
  if chain.length() == 0 {
    empty_loc
  } else {
    { space: chain[0].space, pos: chain[0].box.position }
  }
}

///|
fn player_location_after_prefix(
  prefix : Array[LocatedBox],
  fallback : LocatedPosition,
) -> LocatedPosition {
  if prefix.length() == 0 {
    fallback
  } else {
    { space: prefix[0].space, pos: prefix[0].box.position }
  }
}

///|
fn snapshot_enter_space_as_player(
  snapshot : Snapshot,
  child_space : Int,
  dir : Direction,
) -> Snapshot? {
  match scan_into_space(snapshot, child_space, dir) {
    Empty(empty_loc, chain) => {
      let next = snapshot_move_chain_only(snapshot, chain, empty_loc)
      Some(snapshot_with_player(next, entry_actor_location(chain, empty_loc)))
    }
    Blocked(_) => None
  }
}

///|
fn snapshot_enter_space_with_box(
  snapshot : Snapshot,
  prefix : Array[LocatedBox],
  carried : LocatedBox,
  child_space : Int,
  dir : Direction,
) -> Snapshot? {
  let parent_fallback = { space: carried.space, pos: carried.box.position }
  match scan_into_space(snapshot, child_space, dir) {
    Empty(empty_loc, child_chain) => {
      let entry_loc = entry_actor_location(child_chain, empty_loc)
      let moved_child = snapshot_move_chain_only(
        snapshot, child_chain, empty_loc,
      )
      let removed_carried = snapshot_remove_located_box(moved_child, carried)
      let inserted_carried = snapshot_insert_box(
        removed_carried,
        entry_loc.space,
        { ..carried.box, position: entry_loc.pos },
      )
      let shifted_prefix = snapshot_move_chain_only(
        inserted_carried, prefix, parent_fallback,
      )
      Some(
        snapshot_with_player(
          shifted_prefix,
          player_location_after_prefix(prefix, parent_fallback),
        ),
      )
    }
    Blocked(child_chain) => {
      guard child_chain.length() > 0 else { return None }
      match compose_entities(carried.box.kind, child_chain[0].box.kind) {
        None => None
        Some(kind) => {
          let removed_carried = snapshot_remove_located_box(snapshot, carried)
          let removed_child = snapshot_remove_located_box(
            removed_carried,
            child_chain[0],
          )
          let merged_box = {
            id: "\{carried.box.id}-\{child_chain[0].box.id}",
            kind,
            position: child_chain[0].box.position,
          }
          let merged_snapshot = snapshot_insert_box(
            removed_child,
            child_chain[0].space,
            merged_box,
          )
          let shifted_prefix = snapshot_move_chain_only(
            merged_snapshot, prefix, parent_fallback,
          )
          Some(
            snapshot_with_player(
              shifted_prefix,
              player_location_after_prefix(prefix, parent_fallback),
            ),
          )
        }
      }
    }
  }
}

///|
fn snapshot_try_enter_blocked_space(
  snapshot : Snapshot,
  chain : Array[LocatedBox],
  dir : Direction,
) -> Snapshot? {
  guard chain.length() > 0 else { return None }
  let portal = chain[chain.length() - 1]
  let child_space = match portal.box.kind {
    SpaceBox(index) => index
    _ => return None
  }
  guard entry_position_for_space(snapshot, child_space, dir) is Some(_) else {
    return None
  }
  if chain.length() == 1 {
    snapshot_enter_space_as_player(snapshot, child_space, dir)
  } else {
    let prefix : Array[LocatedBox] = []
    for index in 0..<(chain.length() - 2) {
      prefix.push(chain[index])
    }
    snapshot_enter_space_with_box(
      snapshot,
      prefix,
      chain[chain.length() - 2],
      child_space,
      dir,
    )
  }
}

///|
fn snapshot_squish_chain(
  snapshot : Snapshot,
  chain : Array[LocatedBox],
) -> Snapshot? {
  guard chain.length() >= 2 else { return None }
  let pusher_box = chain[0]
  let pushee_box = chain[1]
  let new_kind = compose_entities(pusher_box.box.kind, pushee_box.box.kind)
  match new_kind {
    None => None
    Some(k) => {
      let merged_box = {
        id: "\{pusher_box.box.id}-\{pushee_box.box.id}",
        kind: k,
        position: pushee_box.box.position,
      }
      let spaces = snapshot.spaces.map(space => {
        ..space,
        boxes: space.boxes.copy(),
      })
      spaces.set(pusher_box.space, {
        ..spaces[pusher_box.space],
        boxes: spaces[pusher_box.space].boxes.filter(box => {
          box.id != pusher_box.box.id
        }),
      })
      spaces.set(pushee_box.space, {
        ..spaces[pushee_box.space],
        boxes: spaces[pushee_box.space].boxes.filter(box => {
          box.id != pushee_box.box.id
        }),
      })
      let merged_boxes = spaces[pushee_box.space].boxes.copy()
      merged_boxes.push(merged_box)
      spaces.set(pushee_box.space, {
        ..spaces[pushee_box.space],
        boxes: merged_boxes,
      })
      Some(
        snapshot_sync_active_space({
          ..snapshot,
          spaces,
          playerLoc: { space: pusher_box.space, pos: pusher_box.box.position },
        }),
      )
    }
  }
}

///|
fn commit_player_move(
  model : GameModel,
  snapshot : Snapshot,
  dir : Direction,
) -> GameModel {
  {
    snapshot: {
      ..snapshot,
      inputHistory: cons(dir, model.snapshot.inputHistory),
      moveCount: model.snapshot.moveCount + 1,
    },
    history: cons(model.snapshot, model.history),
    backups: model.backups,
  }
}

///|
pub fn update_model(model : GameModel, dir : Direction) -> GameModel {
  let snapshot = model.snapshot
  let start = snapshot.playerLoc
  match scan_forward(snapshot, start, dir) {
    Empty(empty_loc, chain) =>
      commit_player_move(
        model,
        snapshot_move_box_chain(snapshot, chain, empty_loc),
        dir,
      ).check_win_condition()
    Blocked(chain) =>
      match snapshot_try_enter_blocked_space(snapshot, chain, dir) {
        Some(next_snapshot) =>
          commit_player_move(model, next_snapshot, dir).check_win_condition()
        None =>
          match snapshot_squish_chain(snapshot, chain) {
            Some(next_snapshot) =>
              commit_player_move(model, next_snapshot, dir).check_win_condition()
            None => model
          }
      }
  }
}
