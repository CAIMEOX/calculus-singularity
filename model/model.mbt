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
  boxes : Array[Box]
} derive(Eq)

///|
fn Snapshot::copy(self : Snapshot) -> Snapshot {
  {
    ..self,
    boxes: self.boxes.copy(),
    spaces: self.spaces.map(space => { boxes: space.boxes.copy() }),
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
fn GameModel::is_out_of_bounds(model : GameModel, pos : Position) -> Bool {
  pos.x < 0 ||
  pos.y < 0 ||
  pos.x >= model.snapshot.width ||
  pos.y >= model.snapshot.height
}

///|
fn snapshot_cell_index(snapshot : Snapshot, pos : Position) -> Int {
  pos.y * snapshot.width + pos.x
}

///|
fn snapshot_box_lookup(snapshot : Snapshot) -> Array[Int] {
  let lookup = Array::make(snapshot.width * snapshot.height, -1)
  snapshot.boxes.eachi((index, box) => {
    lookup.set(snapshot_cell_index(snapshot, box.position), index)
  })
  lookup
}

///|
fn snapshot_get_box(
  snapshot : Snapshot,
  box_lookup : Array[Int],
  pos : Position,
) -> Box? {
  let index = box_lookup[snapshot_cell_index(snapshot, pos)]
  if index >= 0 {
    Some(snapshot.boxes[index])
  } else {
    None
  }
}

///|
fn snapshot_with_root_boxes(
  snapshot : Snapshot,
  boxes : Array[Box],
) -> Snapshot {
  let spaces = snapshot.spaces.copy()
  if snapshot.rootSpace >= 0 && snapshot.rootSpace < spaces.length() {
    spaces.set(snapshot.rootSpace, { boxes, })
  }
  { ..snapshot, boxes, spaces }
}

///|
fn scan_blocked(
  model : GameModel,
  snapshot : Snapshot,
  box_lookup : Array[Int],
  dir : Direction,
  chain : Array[Box],
  pos : Position,
) -> Blocked {
  if model.is_out_of_bounds(pos) {
    Bound
  } else {
    match snapshot_get_box(snapshot, box_lookup, pos) {
      Some({ kind: Wall, .. }) => MeetWall
      Some(box) => {
        chain.push(box)
        scan_blocked(
          model,
          snapshot,
          box_lookup,
          dir,
          chain,
          box.position.get_next_pos(dir),
        )
      }
      None => Empty
    }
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
  let spaces = level.spaces.map(space => { boxes: space.boxes.copy() })
  let snapshot = {
    levelId: level.id,
    rootSpace: level.rootSpace,
    width: level.width,
    height: level.height,
    player: level.playerStart,
    playerLoc: level.playerStartLoc,
    boxes: level.boxes.copy(),
    targets: FixedArray::from_array(level.targets),
    spaces,
    moveCount: 0,
    isSolved: false,
    inputHistory: empty(),
  }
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
  let box_lookup = snapshot_box_lookup(model.snapshot)
  let solved = model.snapshot.targets.all(t => {
    let box_at_target = snapshot_get_box(model.snapshot, box_lookup, t.position)
    match (box_at_target, t.requiredKind) {
      (Some(b), Some(req_kind)) => b.kind == req_kind
      (Some(_), None) => true
      _ => false
    }
  })
  { ..model, snapshot: { ..model.snapshot, isSolved: solved } }
}

///|
pub fn update_model(model : GameModel, dir : Direction) -> GameModel {
  let snapshot = model.snapshot
  let box_lookup = snapshot_box_lookup(snapshot)
  let next_pos = snapshot.player.get_next_pos(dir)
  guard !model.is_out_of_bounds(next_pos) else { model }
  guard snapshot_get_box(snapshot, box_lookup, next_pos) is Some(first_box) else {
    {
      snapshot: {
        ..snapshot,
        player: next_pos,
        playerLoc: { ..snapshot.playerLoc, pos: next_pos },
        inputHistory: cons(dir, snapshot.inputHistory),
        moveCount: snapshot.moveCount + 1,
      },
      history: cons(snapshot, model.history),
      backups: model.backups,
    }
  }
  if first_box.kind is Wall {
    model
  } else {
    let chain = [first_box]
    let blocked = scan_blocked(
      model,
      snapshot,
      box_lookup,
      dir,
      chain,
      first_box.position.get_next_pos(dir),
    )
    (match blocked {
      Empty => model.push_chain(dir, chain)
      Bound => model.squish(dir, chain)
      MeetWall => model.squish(dir, chain)
    }).check_win_condition()
  }
}

///|
fn GameModel::squish(
  model : GameModel,
  dir : Direction,
  chain : Array[Box],
) -> GameModel {
  guard chain.length() >= 2 else { model }
  let pusher_box = chain[0]
  let pushee_box = chain[1]
  let new_kind = compose_entities(pusher_box.kind, pushee_box.kind)
  match new_kind {
    None => model
    Some(k) => {
      let box = {
        id: "\{pusher_box.id}-\{pushee_box.id}",
        kind: k,
        position: pushee_box.position,
      }
      let remaining_boxes = model.snapshot.boxes.filter(b => {
        b.id != pusher_box.id && b.id != pushee_box.id
      })
      remaining_boxes.push(box)
      {
        snapshot: {
          ..snapshot_with_root_boxes(model.snapshot, remaining_boxes),
          player: pusher_box.position,
          playerLoc: { ..model.snapshot.playerLoc, pos: pusher_box.position },
          inputHistory: cons(dir, model.snapshot.inputHistory),
          moveCount: model.snapshot.moveCount + 1,
        },
        history: cons(model.snapshot, model.history),
        backups: model.backups,
      }
    }
  }
}

///|
fn GameModel::push_chain(
  model : GameModel,
  dir : Direction,
  chain : Array[Box],
) -> GameModel {
  let new_boxes = model.snapshot.boxes.map(b => {
    guard chain.iter().any(c => c.id == b.id) else { b }
    { ..b, position: b.position.get_next_pos(dir) }
  })
  {
    snapshot: {
      ..snapshot_with_root_boxes(model.snapshot, new_boxes),
      player: model.snapshot.player.get_next_pos(dir),
      playerLoc: {
        ..model.snapshot.playerLoc,
        pos: model.snapshot.player.get_next_pos(dir),
      },
      inputHistory: cons(dir, model.snapshot.inputHistory),
      moveCount: model.snapshot.moveCount + 1,
    },
    history: cons(model.snapshot, model.history),
    backups: model.backups,
  }
}

///|
priv enum Blocked {
  Bound
  MeetWall
  Empty
}
