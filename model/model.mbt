///|
using @list {type List, cons}

///|
struct GameModel {
  snapshot : Snapshot
  history : List[Snapshot]
  backups : List[Backup]
}

///|
#derive(Eq)
struct Backup {
  timestamp : Int32
  model : Snapshot
  history : List[Snapshot]
}

///|
#derive(Eq, ToJson, @json.FromJson)
pub(all) struct Level {
  id : Int32
  name : String
  description : String
  width : Int32
  height : Int32
  playerStart : Position
  rootSpace : Int32
  playerStartLoc : LocatedPosition
  boxes : Array[Box]
  targets : Array[Target]
  spaces : Array[Space]
  abstractions : Array[RoomAbstraction]?
}

///|
#derive(Eq)
struct Snapshot {
  levelId : Int32
  rootSpace : Int32
  width : Int32
  height : Int32
  player : Position
  playerLoc : RuntimePosition
  inputHistory : @list.List[Direction]
  boxes : Array[Box]
  targets : FixedArray[Target]
  spaces : Array[SpaceSnapshot]
  portals : Array[PortalSpec]
  instances : Array[InstanceNode]
  moveCount : Int32
  lastMove : MoveTrace?
  isSolved : Bool
}

///|
#derive(Eq, ToJson, @json.FromJson)
pub(all) struct Target {
  id : String
  position : Position
  requiredKind : EntityKind?
}

///|
pub fn Target::accepts(self : Target, kind : EntityKind) -> Bool {
  match self.requiredKind {
    Some(required) => required == kind
    None => true
  }
}

///|
#derive(Eq)
struct SpaceSnapshot {
  width : Int32
  height : Int32
  openings : SpaceOpenings
  boxes : Array[Box]
  targets : FixedArray[Target]
  abstraction : RoomAbstraction?
}

///|
#derive(Eq)
priv struct PortalSpec {
  id : String
  parentSpace : Int32
  hostBoxId : String
  childSpace : Int32
}

///|
#derive(Eq)
priv struct InstanceNode {
  id : Int32
  space : Int32
  neighbors : Map[String, Int32]
}

///|
fn Snapshot::copy(self : Snapshot) -> Snapshot {
  {
    ..self,
    boxes: self.boxes.copy(),
    spaces: self.spaces.map(space => { ..space, boxes: space.boxes.copy(), }),
    instances: self.instances.map(instance => {
      ..instance,
      neighbors: instance.neighbors.copy(),
    }),
  }
}

///|
fn Position::get_next_pos(pos : Position, dir : Direction) -> Position {
  match dir {
    Up => { x: pos.x, y: pos.y - 1, }
    Down => { x: pos.x, y: pos.y + 1, }
    Left => { x: pos.x - 1, y: pos.y, }
    Right => { x: pos.x + 1, y: pos.y, }
  }
}

///|
#derive(Eq)
priv struct ViewStep {
  portalId : String
  entering : Bool
}

///|
#derive(Eq)
priv struct RuntimePosition {
  instanceId : Int32
  pos : Position
  viewTrail : List[ViewStep]
  arrival : PortalCrossing?
}

///|
priv struct LocatedBox {
  loc : RuntimePosition
  box : Box
}

///|
priv enum ScanResult {
  Empty(RuntimePosition, Array[LocatedBox])
  Blocked(Array[LocatedBox])
}

///|
fn position_through_portal(
  from : RuntimePosition,
  instance_id : Int32,
  pos : Position,
  portal_id : String,
  entering : Bool,
  arrival : PortalCrossing?,
) -> RuntimePosition {
  let view_trail = match from.viewTrail {
    More(step, tail~) if step.portalId == portal_id && step.entering != entering =>
      tail
    _ => cons({ portalId: portal_id, entering, }, from.viewTrail)
  }
  { instanceId: instance_id, pos, viewTrail: view_trail, arrival, }
}

///|
fn find_space_path(
  spaces : Array[Space],
  current_space : Int32,
  target_space : Int32,
  visited : Map[Int32, Bool],
) -> Array[String]? {
  if current_space == target_space {
    return Some([])
  }
  let next_visited = visited.copy()
  next_visited[current_space] = true
  for box in spaces[current_space].boxes {
    match box.kind {
      SpaceBox(child_space) =>
        if next_visited.get(child_space) is None {
          match
            find_space_path(spaces, child_space, target_space, next_visited) {
            Some(path) => {
              let next = [portal_id(current_space, box.id)]
              for portal in path {
                next.push(portal)
              }
              return Some(next)
            }
            None => ()
          }
        }
      _ => ()
    }
  }
  None
}

///|
fn portal_id(parent_space : Int32, host_box_id : String) -> String {
  "\{parent_space}:\{host_box_id}"
}

///|
fn level_portals(level : Level) -> Array[PortalSpec] {
  let portals : Array[PortalSpec] = []
  for parent_space in 0..<level.spaces.length() {
    for box in level.spaces[parent_space].boxes {
      match box.kind {
        SpaceBox(child_space) =>
          portals.push({
            id: portal_id(parent_space, box.id),
            parentSpace: parent_space,
            hostBoxId: box.id,
            childSpace: child_space,
          })
        _ => ()
      }
    }
  }
  portals
}

///|
fn find_portal(portals : Array[PortalSpec], portal_id : String) -> PortalSpec? {
  for portal in portals {
    if portal.id == portal_id {
      return Some(portal)
    }
  }
  None
}

///|
fn initial_runtime_state(
  level : Level,
) -> (Array[PortalSpec], Array[InstanceNode], RuntimePosition) {
  let portals = level_portals(level)
  let path = match
    find_space_path(
      level.spaces,
      level.rootSpace,
      level.playerStartLoc.space,
      Map([]),
    ) {
    Some(path) => path
    None => []
  }
  let instances : Array[InstanceNode] = [
    { id: 0, space: level.rootSpace, neighbors: Map([]), },
  ]
  let mut current_instance = 0
  let mut view_trail : List[ViewStep] = List([])
  for portal_id in path {
    match find_portal(portals, portal_id) {
      Some(portal) => {
        let next_instance = instances.length()
        let current = instances[current_instance]
        let current_neighbors = current.neighbors.copy()
        current_neighbors[portal_id] = next_instance
        let child_neighbors : Map[String, Int32] = Map([])
        child_neighbors[portal_id] = current_instance
        instances.set(current_instance, {
          ..current,
          neighbors: current_neighbors,
        })
        instances.push({
          id: next_instance,
          space: portal.childSpace,
          neighbors: child_neighbors,
        })
        current_instance = next_instance
        view_trail = cons({ portalId: portal_id, entering: true, }, view_trail)
      }
      None => ()
    }
  }
  (
    portals,
    instances,
    {
      instanceId: current_instance,
      pos: level.playerStartLoc.pos,
      viewTrail: view_trail,
      arrival: None,
    },
  )
}

///|
fn snapshot_instance(snapshot : Snapshot, instance_id : Int32) -> InstanceNode {
  snapshot.instances[instance_id]
}

///|
fn snapshot_instance_space_id(
  snapshot : Snapshot,
  instance_id : Int32,
) -> Int32 {
  snapshot_instance(snapshot, instance_id).space
}

///|
fn ensure_neighbor_instance(
  snapshot : Snapshot,
  instance_id : Int32,
  portal_id : String,
) -> (Snapshot, Int32)? {
  let instance = snapshot_instance(snapshot, instance_id)
  match instance.neighbors.get(portal_id) {
    Some(neighbor) => Some((snapshot, neighbor))
    None =>
      match find_portal(snapshot.portals, portal_id) {
        Some(portal) => {
          let next_space = if instance.space == portal.parentSpace {
            portal.childSpace
          } else if instance.space == portal.childSpace {
            portal.parentSpace
          } else {
            return None
          }
          let next_instance = snapshot.instances.length()
          let instances = snapshot.instances.map(node => {
            ..node,
            neighbors: node.neighbors.copy(),
          })
          let updated_neighbors = instances[instance_id].neighbors.copy()
          updated_neighbors[portal_id] = next_instance
          let next_neighbors : Map[String, Int32] = Map([])
          next_neighbors[portal_id] = instance_id
          instances.set(instance_id, {
            ..instances[instance_id],
            neighbors: updated_neighbors,
          })
          instances.push({
            id: next_instance,
            space: next_space,
            neighbors: next_neighbors,
          })
          Some(({ ..snapshot, instances, }, next_instance))
        }
        None => None
      }
  }
}

///|
fn snapshot_active_space_id(snapshot : Snapshot) -> Int32 {
  let player_space = snapshot_instance_space_id(
    snapshot,
    snapshot.playerLoc.instanceId,
  )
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
fn snapshot_space(snapshot : Snapshot, space_id : Int32) -> SpaceSnapshot {
  snapshot.spaces[space_id]
}

///|
fn snapshot_space_in_bounds(
  snapshot : Snapshot,
  space_id : Int32,
  pos : Position,
) -> Bool {
  let space = snapshot_space(snapshot, space_id)
  pos.x >= 0 && pos.y >= 0 && pos.x < space.width && pos.y < space.height
}

///|
fn snapshot_space_cell_index(space : SpaceSnapshot, pos : Position) -> Int32 {
  pos.y * space.width + pos.x
}

///|
fn snapshot_space_box_lookup(
  snapshot : Snapshot,
  space_id : Int32,
) -> Array[Int32] {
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
  space_id : Int32,
  box_lookup : Array[Int32],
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
fn find_box_in_space_by_id(
  snapshot : Snapshot,
  space_id : Int32,
  box_id : String,
) -> Box? {
  for box in snapshot.spaces[space_id].boxes {
    if box.id == box_id {
      return Some(box)
    }
  }
  None
}

///|
fn entry_position_for_space(
  snapshot : Snapshot,
  space_id : Int32,
  dir : Direction,
) -> Position? {
  let space = snapshot_space(snapshot, space_id)
  match dir {
    Up =>
      match space.openings.bottom {
        Some(opening) if opening.offset >= 0 && opening.offset < space.width =>
          Some({ x: opening.offset, y: space.height - 1, })
        _ => None
      }
    Down =>
      match space.openings.top {
        Some(opening) if opening.offset >= 0 && opening.offset < space.width =>
          Some({ x: opening.offset, y: 0, })
        _ => None
      }
    Left =>
      match space.openings.right {
        Some(opening) if opening.offset >= 0 && opening.offset < space.height =>
          Some({ x: space.width - 1, y: opening.offset, })
        _ => None
      }
    Right =>
      match space.openings.left {
        Some(opening) if opening.offset >= 0 && opening.offset < space.height =>
          Some({ x: 0, y: opening.offset, })
        _ => None
      }
  }
}

///|
fn exit_target_location(
  snapshot : Snapshot,
  from : RuntimePosition,
  dir : Direction,
) -> (Snapshot, RuntimePosition?) {
  let space_id = snapshot_instance_space_id(snapshot, from.instanceId)
  let space = snapshot_space(snapshot, space_id)
  let opening = match dir {
    Up =>
      match space.openings.top {
        Some(value) if from.pos.y == 0 && value.offset == from.pos.x =>
          Some(value)
        _ => None
      }
    Down =>
      match space.openings.bottom {
        Some(value) if from.pos.y == space.height - 1 &&
          value.offset == from.pos.x => Some(value)
        _ => None
      }
    Left =>
      match space.openings.left {
        Some(value) if from.pos.x == 0 && value.offset == from.pos.y =>
          Some(value)
        _ => None
      }
    Right =>
      match space.openings.right {
        Some(value) if from.pos.x == space.width - 1 &&
          value.offset == from.pos.y => Some(value)
        _ => None
      }
  }
  guard opening is Some(target_opening) else { return (snapshot, None) }
  match
    ensure_neighbor_instance(
      snapshot,
      from.instanceId,
      target_opening.viaPortal,
    ) {
    Some((next_snapshot, target_instance)) =>
      match find_portal(next_snapshot.portals, target_opening.viaPortal) {
        Some(portal) => {
          let target_space = snapshot_instance_space_id(
            next_snapshot, target_instance,
          )
          if target_space == portal.parentSpace {
            match
              find_box_in_space_by_id(
                next_snapshot,
                portal.parentSpace,
                portal.hostBoxId,
              ) {
              Some(host_box) => {
                let target = host_box.position.get_next_pos(dir)
                if snapshot_space_in_bounds(next_snapshot, target_space, target) {
                  (
                    next_snapshot,
                    Some(
                      position_through_portal(
                        from,
                        target_instance,
                        target,
                        portal.id,
                        false,
                        Some({
                          portal: portal_at(portal, host_box.position),
                          entering: false,
                          side: movement_side(dir),
                          opening: from.pos,
                        }),
                      ),
                    ),
                  )
                } else {
                  (next_snapshot, None)
                }
              }
              None => (next_snapshot, None)
            }
          } else if target_space == portal.childSpace {
            let host = find_box_in_space_by_id(
              next_snapshot,
              portal.parentSpace,
              portal.hostBoxId,
            )
            (
              next_snapshot,
              entry_position_for_space(next_snapshot, target_space, dir).map(pos => {
                position_through_portal(
                  from,
                  target_instance,
                  pos,
                  portal.id,
                  true,
                  host.map(box => {
                    portal: portal_at(portal, box.position),
                    entering: true,
                    side: entry_side(dir),
                    opening: pos,
                  }),
                )
              }),
            )
          } else {
            (next_snapshot, None)
          }
        }
        None => (next_snapshot, None)
      }
    None => (snapshot, None)
  }
}

///|
fn next_step_location(
  snapshot : Snapshot,
  from : RuntimePosition,
  dir : Direction,
) -> (Snapshot, RuntimePosition?) {
  let space_id = snapshot_instance_space_id(snapshot, from.instanceId)
  let next_pos = from.pos.get_next_pos(dir)
  if snapshot_space_in_bounds(snapshot, space_id, next_pos) {
    (snapshot, Some({ ..from, pos: next_pos, arrival: None, }))
  } else {
    exit_target_location(snapshot, from, dir)
  }
}

///|
fn scan_target(
  snapshot : Snapshot,
  target_loc : RuntimePosition?,
  dir : Direction,
  visited : Map[String, Bool],
) -> (Snapshot, ScanResult) {
  guard target_loc is Some(cursor) else { return (snapshot, Blocked([])) }
  let next_visited = visited.copy()
  let space_id = snapshot_instance_space_id(snapshot, cursor.instanceId)
  let key = "\{cursor.instanceId}:\{cursor.pos.x}:\{cursor.pos.y}"
  if next_visited.get(key) is Some(_) {
    (snapshot, Blocked([]))
  } else {
    next_visited[key] = true
    let lookup = snapshot_space_box_lookup(snapshot, space_id)
    match snapshot_get_box(snapshot, space_id, lookup, cursor.pos) {
      Some({ kind: Wall, .. }) => (snapshot, Blocked([]))
      Some(box) => {
        let (next_snapshot, next_loc) = next_step_location(
          snapshot, cursor, dir,
        )
        let (scanned_snapshot, next_result) = scan_target(
          next_snapshot, next_loc, dir, next_visited,
        )
        match next_result {
          Empty(empty_loc, chain) => {
            let next_chain : Array[LocatedBox] = [{ loc: cursor, box, }]
            for item in chain {
              next_chain.push(item)
            }
            (scanned_snapshot, Empty(empty_loc, next_chain))
          }
          Blocked(chain) => {
            let next_chain : Array[LocatedBox] = [{ loc: cursor, box, }]
            for item in chain {
              next_chain.push(item)
            }
            (scanned_snapshot, Blocked(next_chain))
          }
        }
      }
      None => (snapshot, Empty(cursor, []))
    }
  }
}

///|
fn scan_forward(
  snapshot : Snapshot,
  start : RuntimePosition,
  dir : Direction,
) -> (Snapshot, ScanResult) {
  let (next_snapshot, next_loc) = next_step_location(snapshot, start, dir)
  scan_target(next_snapshot, next_loc, dir, Map([]))
}

///|
fn scan_into_space(
  snapshot : Snapshot,
  host : LocatedBox,
  child_space : Int32,
  dir : Direction,
) -> (Snapshot, ScanResult) {
  let portal_loc = host.loc
  let parent_space = snapshot_instance_space_id(snapshot, portal_loc.instanceId)
  let portal_id = portal_id(parent_space, host.box.id)
  let portal : SpacePortal = {
    id: portal_id,
    parentSpace: parent_space,
    childSpace: child_space,
    hostBoxId: host.box.id,
    hostPosition: host.box.position,
  }
  match ensure_neighbor_instance(snapshot, portal_loc.instanceId, portal_id) {
    Some((next_snapshot, target_instance)) =>
      if snapshot_instance_space_id(next_snapshot, target_instance) ==
        child_space {
        scan_target(
          next_snapshot,
          entry_position_for_space(next_snapshot, child_space, dir).map(pos => {
            position_through_portal(
              portal_loc,
              target_instance,
              pos,
              portal_id,
              true,
              Some({
                portal,
                entering: true,
                side: entry_side(dir),
                opening: pos,
              }),
            )
          }),
          dir,
          Map([]),
        )
      } else {
        (next_snapshot, Blocked([]))
      }
    None => (snapshot, Blocked([]))
  }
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
  let level = level.normalize_space_boxes()
  let (portals, instances, player_loc) = initial_runtime_state(level)
  let spaces : Array[SpaceSnapshot] = level.spaces.mapi((space_id, space) => {
    width: space.width,
    height: space.height,
    openings: space.openings,
    boxes: space.boxes.copy(),
    targets: FixedArray::from_array(space.targets),
    abstraction: level.room_abstraction(space_id),
  })
  let snapshot = snapshot_sync_active_space({
    levelId: level.id,
    rootSpace: level.rootSpace,
    width: 0,
    height: 0,
    player: level.playerStartLoc.pos,
    playerLoc: player_loc,
    boxes: [],
    targets: FixedArray::from_array([]),
    spaces,
    portals,
    instances,
    moveCount: 0,
    lastMove: None,
    isSolved: false,
    inputHistory: List([]),
  })
  { snapshot, history: List([]), backups: List([]), }
}

///|
pub fn undo(model : GameModel) -> GameModel {
  guard model.history is More(snapshot, tail=history) else { model }
  { snapshot, backups: model.backups, history, }
}

///|
pub fn create_backup(model : GameModel, timestamp : Int32) -> GameModel {
  {
    ..model,
    backups: cons(
      { timestamp, model: model.snapshot.copy(), history: model.history, },
      model.backups,
    ),
  }
}

///|
pub fn restore_backup(model : GameModel, id : Int32) -> GameModel {
  let backup = model.backups.find(b => b.timestamp == id)
  guard backup is Some(b) else { model }
  { snapshot: b.model, history: b.history, backups: model.backups, }
}

///|
pub fn jump_to_history(model : GameModel, id : Int32) -> GameModel {
  let mvc = model.snapshot.moveCount
  guard id < mvc else { model }
  let id = if id < 0 { mvc - 1 } else { mvc - id - 1 }
  let snapshot = model.history.unsafe_nth(id)
  let restoreHistory = model.history.drop(id)
  { snapshot, history: restoreHistory, backups: model.backups, }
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
      if box_at_target is Some(box) && target.accepts(box.kind) {
        ()
      } else {
        solved = false
      }
    }
  }
  { ..model, snapshot: { ..model.snapshot, isSolved: solved, }, }
}

///|
fn snapshot_move_box_chain(
  snapshot : Snapshot,
  chain : Array[LocatedBox],
  empty_loc : RuntimePosition,
  moves : Array[BoxMove],
) -> Snapshot {
  let moved = snapshot_move_chain_only(snapshot, chain, empty_loc, moves)
  let player_loc = if chain.length() == 0 {
    empty_loc
  } else {
    { ..chain[0].loc, pos: chain[0].box.position, }
  }
  snapshot_sync_active_space({ ..moved, playerLoc: player_loc, })
}

///|
fn snapshot_move_chain_only(
  snapshot : Snapshot,
  chain : Array[LocatedBox],
  empty_loc : RuntimePosition,
  moves : Array[BoxMove],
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
      { ..chain[index + 1].loc, pos: chain[index + 1].box.position, }
    } else {
      empty_loc
    }
    trace_box_move(moves, snapshot, current, destination)
    let current_space = snapshot_instance_space_id(
      snapshot,
      current.loc.instanceId,
    )
    let destination_space = snapshot_instance_space_id(
      snapshot,
      destination.instanceId,
    )
    spaces.set(current_space, {
      ..spaces[current_space],
      boxes: spaces[current_space].boxes.filter(box => box.id != current.box.id),
    })
    let moved_box = { ..current.box, position: destination.pos, }
    let destination_boxes = spaces[destination_space].boxes.copy()
    destination_boxes.push(moved_box)
    spaces.set(destination_space, {
      ..spaces[destination_space],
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
  let target_space = snapshot_instance_space_id(snapshot, target.loc.instanceId)
  spaces.set(target_space, {
    ..spaces[target_space],
    boxes: spaces[target_space].boxes.filter(box => box.id != target.box.id),
  })
  { ..snapshot, spaces, }
}

///|
fn snapshot_insert_box(
  snapshot : Snapshot,
  instance_id : Int32,
  box : Box,
) -> Snapshot {
  let spaces = snapshot.spaces.map(space => {
    ..space,
    boxes: space.boxes.copy(),
  })
  let space_id = snapshot_instance_space_id(snapshot, instance_id)
  let boxes = spaces[space_id].boxes.copy()
  boxes.push(box)
  spaces.set(space_id, { ..spaces[space_id], boxes, })
  { ..snapshot, spaces, }
}

///|
fn snapshot_with_player(
  snapshot : Snapshot,
  player_loc : RuntimePosition,
) -> Snapshot {
  snapshot_sync_active_space({ ..snapshot, playerLoc: player_loc, })
}

///|
fn entry_actor_location(
  chain : Array[LocatedBox],
  empty_loc : RuntimePosition,
) -> RuntimePosition {
  if chain.length() == 0 {
    empty_loc
  } else {
    { ..chain[0].loc, pos: chain[0].box.position, }
  }
}

///|
fn player_location_after_prefix(
  prefix : Array[LocatedBox],
  fallback : RuntimePosition,
) -> RuntimePosition {
  if prefix.length() == 0 {
    fallback
  } else {
    { ..prefix[0].loc, pos: prefix[0].box.position, }
  }
}

///|
fn snapshot_enter_space_as_player(
  snapshot : Snapshot,
  portal : LocatedBox,
  dir : Direction,
  moves : Array[BoxMove],
) -> Snapshot? {
  let child_space = match portal.box.kind {
    SpaceBox(index) => index
    _ => return None
  }
  match scan_into_space(snapshot, portal, child_space, dir) {
    (next_snapshot, Empty(empty_loc, chain)) => {
      let next = snapshot_move_chain_only(
        { ..snapshot, instances: next_snapshot.instances, },
        chain,
        empty_loc,
        moves,
      )
      Some(snapshot_with_player(next, entry_actor_location(chain, empty_loc)))
    }
    (_, Blocked(_)) => None
  }
}

///|
fn snapshot_enter_space_with_box(
  snapshot : Snapshot,
  prefix : Array[LocatedBox],
  carried : LocatedBox,
  portal : LocatedBox,
  dir : Direction,
  moves : Array[BoxMove],
) -> Snapshot? {
  let child_space = match portal.box.kind {
    SpaceBox(index) => index
    _ => return None
  }
  let parent_fallback = { ..carried.loc, pos: carried.box.position, }
  match scan_into_space(snapshot, portal, child_space, dir) {
    (next_snapshot, Empty(empty_loc, child_chain)) => {
      let entry_loc = entry_actor_location(child_chain, empty_loc)
      let moved_child = snapshot_move_chain_only(
        { ..snapshot, instances: next_snapshot.instances, },
        child_chain,
        empty_loc,
        moves,
      )
      trace_box_move(moves, moved_child, carried, entry_loc)
      let removed_carried = snapshot_remove_located_box(moved_child, carried)
      let inserted_carried = snapshot_insert_box(
        removed_carried,
        entry_loc.instanceId,
        { ..carried.box, position: entry_loc.pos, },
      )
      let shifted_prefix = snapshot_move_chain_only(
        inserted_carried, prefix, parent_fallback, moves,
      )
      Some(
        snapshot_with_player(
          shifted_prefix,
          player_location_after_prefix(prefix, parent_fallback),
        ),
      )
    }
    (next_snapshot, Blocked(child_chain)) => {
      guard child_chain.length() > 0 else { return None }
      match compose_entities(carried.box.kind, child_chain[0].box.kind) {
        None => None
        Some(kind) => {
          let removed_carried = snapshot_remove_located_box(
            { ..snapshot, instances: next_snapshot.instances, },
            carried,
          )
          let removed_child = snapshot_remove_located_box(
            removed_carried,
            child_chain[0],
          )
          let merged_box = {
            id: "\{carried.box.id}-\{child_chain[0].box.id}",
            kind,
            position: child_chain[0].box.position,
          }
          trace_box_move(
            moves,
            removed_child,
            carried,
            child_chain[0].loc,
            merged_into=merged_box.id,
          )
          trace_box_move(
            moves,
            removed_child,
            child_chain[0],
            { ..child_chain[0].loc, arrival: None, },
            merged_into=merged_box.id,
          )
          let merged_snapshot = snapshot_insert_box(
            removed_child,
            child_chain[0].loc.instanceId,
            merged_box,
          )
          let shifted_prefix = snapshot_move_chain_only(
            merged_snapshot, prefix, parent_fallback, moves,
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
  moves : Array[BoxMove],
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
    snapshot_enter_space_as_player(snapshot, portal, dir, moves)
  } else {
    let prefix : Array[LocatedBox] = []
    for index in 0..<(chain.length() - 2) {
      prefix.push(chain[index])
    }
    snapshot_enter_space_with_box(
      snapshot,
      prefix,
      chain[chain.length() - 2],
      portal,
      dir,
      moves,
    )
  }
}

///|
fn snapshot_squish_chain(
  snapshot : Snapshot,
  chain : Array[LocatedBox],
  dir : Direction,
  moves : Array[BoxMove],
) -> Snapshot? {
  guard chain.length() >= 2 else { return None }
  let pusher_box = chain[0]
  let pushee_box = chain[1]
  let new_kind = match pushee_box.box.kind {
    SpaceBox(child_space) =>
      abstraction_application_kind(
        snapshot,
        pusher_box.box.kind,
        child_space,
        dir,
      )
    kind => compose_entities(pusher_box.box.kind, kind)
  }
  match new_kind {
    None => None
    Some(k) => {
      let merged_box = {
        id: "\{pusher_box.box.id}-\{pushee_box.box.id}",
        kind: k,
        position: pushee_box.box.position,
      }
      trace_box_move(
        moves,
        snapshot,
        pusher_box,
        pushee_box.loc,
        merged_into=merged_box.id,
      )
      trace_box_move(
        moves,
        snapshot,
        pushee_box,
        { ..pushee_box.loc, arrival: None, },
        merged_into=merged_box.id,
      )
      let spaces = snapshot.spaces.map(space => {
        ..space,
        boxes: space.boxes.copy(),
      })
      let pusher_space = snapshot_instance_space_id(
        snapshot,
        pusher_box.loc.instanceId,
      )
      let pushee_space = snapshot_instance_space_id(
        snapshot,
        pushee_box.loc.instanceId,
      )
      spaces.set(pusher_space, {
        ..spaces[pusher_space],
        boxes: spaces[pusher_space].boxes.filter(box => {
          box.id != pusher_box.box.id
        }),
      })
      spaces.set(pushee_space, {
        ..spaces[pushee_space],
        boxes: spaces[pushee_space].boxes.filter(box => {
          box.id != pushee_box.box.id
        }),
      })
      let merged_boxes = spaces[pushee_space].boxes.copy()
      merged_boxes.push(merged_box)
      spaces.set(pushee_space, { ..spaces[pushee_space], boxes: merged_boxes, })
      let portals = match pushee_box.box.kind {
        SpaceBox(child_space) => {
          let consumed = portal_id(pushee_space, pushee_box.box.id)
          if child_space != snapshot.rootSpace &&
            !spaces.any(space => boxes_reference_space(space.boxes, child_space)) {
            // A room with no remaining host cannot contribute goals.
            spaces[child_space] = {
              ..spaces[child_space],
              targets: FixedArray::from_array([]),
            }
          }
          snapshot.portals.filter(portal => portal.id != consumed)
        }
        _ => snapshot.portals
      }
      Some(
        snapshot_sync_active_space({
          ..snapshot,
          spaces,
          portals,
          playerLoc: { ..pusher_box.loc, pos: pusher_box.box.position, },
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
  moves : Array[BoxMove],
) -> GameModel {
  {
    snapshot: {
      ..snapshot,
      inputHistory: cons(dir, model.snapshot.inputHistory),
      moveCount: model.snapshot.moveCount + 1,
      lastMove: Some({
        player: trace_piece_move(
          snapshot,
          model.snapshot.playerLoc,
          snapshot.playerLoc,
        ),
        boxes: moves,
      }),
    },
    history: cons(model.snapshot, model.history),
    backups: model.backups,
  }
}

///|
pub fn update_model(model : GameModel, dir : Direction) -> GameModel {
  let snapshot = model.snapshot
  let start = snapshot.playerLoc
  let moves = []
  match scan_forward(snapshot, start, dir) {
    (scanned_snapshot, Empty(empty_loc, chain)) =>
      commit_player_move(
        model,
        snapshot_move_box_chain(scanned_snapshot, chain, empty_loc, moves),
        dir,
        moves,
      ).check_win_condition()
    (scanned_snapshot, Blocked(chain)) =>
      match
        snapshot_try_enter_blocked_space(scanned_snapshot, chain, dir, moves) {
        Some(next_snapshot) =>
          commit_player_move(model, next_snapshot, dir, moves).check_win_condition()
        None =>
          match snapshot_squish_chain(scanned_snapshot, chain, dir, moves) {
            Some(next_snapshot) =>
              commit_player_move(model, next_snapshot, dir, moves).check_win_condition()
            None => model
          }
      }
  }
}
