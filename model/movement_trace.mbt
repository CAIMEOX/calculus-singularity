///|
#derive(Eq)
pub(all) struct SpacePortal {
  id : String
  parentSpace : Int32
  childSpace : Int32
  hostBoxId : String
  hostPosition : Position
}

///|
#derive(Eq)
pub(all) struct PortalCrossing {
  portal : SpacePortal
  entering : Bool
  side : SpaceSide
  opening : Position
}

///|
#derive(Eq)
pub(all) struct MoveLocation {
  space : Int32
  instance : Int32
  pos : Position
}

///|
#derive(Eq)
pub(all) struct PieceMove {
  from : MoveLocation
  to : MoveLocation
  crossing : PortalCrossing?
}

///|
#derive(Eq)
pub(all) struct BoxMove {
  id : String
  kind : EntityKind
  travel : PieceMove
  mergedInto : String?
}

///|
#derive(Eq)
pub(all) struct MoveTrace {
  player : PieceMove
  boxes : Array[BoxMove]
}

///|
fn portal_at(portal : PortalSpec, position : Position) -> SpacePortal {
  {
    id: portal.id,
    parentSpace: portal.parentSpace,
    childSpace: portal.childSpace,
    hostBoxId: portal.hostBoxId,
    hostPosition: position,
  }
}

///|
fn movement_side(dir : Direction) -> SpaceSide {
  match dir {
    Up => TopSide
    Right => RightSide
    Down => BottomSide
    Left => LeftSide
  }
}

///|
fn entry_side(dir : Direction) -> SpaceSide {
  match dir {
    Up => BottomSide
    Right => LeftSide
    Down => TopSide
    Left => RightSide
  }
}

///|
fn move_location(snapshot : Snapshot, loc : RuntimePosition) -> MoveLocation {
  {
    space: snapshot_instance_space_id(snapshot, loc.instanceId),
    instance: loc.instanceId,
    pos: loc.pos,
  }
}

///|
fn trace_piece_move(
  snapshot : Snapshot,
  from : RuntimePosition,
  to : RuntimePosition,
) -> PieceMove {
  {
    from: move_location(snapshot, from),
    to: move_location(snapshot, to),
    crossing: to.arrival,
  }
}

///|
fn trace_box_move(
  moves : Array[BoxMove],
  snapshot : Snapshot,
  current : LocatedBox,
  destination : RuntimePosition,
  merged_into? : String,
) -> Unit {
  moves.push({
    id: current.box.id,
    kind: current.box.kind,
    travel: trace_piece_move(snapshot, current.loc, destination),
    mergedInto: merged_into,
  })
}

///|
pub fn model_last_move(model : GameModel) -> MoveTrace? {
  model.snapshot.lastMove
}

///|
pub fn model_player_location(model : GameModel) -> MoveLocation {
  move_location(model.snapshot, model.snapshot.playerLoc)
}
