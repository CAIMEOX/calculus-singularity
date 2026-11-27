///|
let counter : Ref[Int32] = Ref(10000)

///|
const MAX_SIZE = 30

///|
fn closed_space_openings() -> SpaceOpenings {
  { top: None, right: None, bottom: None, left: None, }
}

///|
fn clamp_opening(opening : SpaceOpening?, limit : Int32) -> SpaceOpening? {
  match opening {
    Some(value) if value.offset >= 0 && value.offset < limit => Some(value)
    _ => None
  }
}

///|
fn default_space(width~ : Int32 = 6, height~ : Int32 = 6) -> Space {
  { width, height, openings: closed_space_openings(), boxes: [], targets: [], }
}

///|
pub fn make_space_level(
  id : Int32,
  name : String,
  description : String,
  root_space : Int32,
  player_start : LocatedPosition,
  spaces : Array[Space],
  abstractions? : Array[RoomAbstraction],
) -> Level {
  let safe_root = if root_space >= 0 && root_space < spaces.length() {
    root_space
  } else {
    0
  }
  let root = spaces[safe_root]
  let level : Level = {
    id,
    name,
    description,
    width: root.width,
    height: root.height,
    playerStart: if player_start.space == safe_root {
      player_start.pos
    } else {
      { x: 0, y: 0, }
    },
    rootSpace: safe_root,
    playerStartLoc: player_start,
    boxes: root.boxes,
    targets: root.targets,
    spaces,
    abstractions,
  }
  level.normalize_space_boxes()
}

///|
pub fn make_single_space_level(
  id : Int32,
  name : String,
  description : String,
  width : Int32,
  height : Int32,
  player_start : Position,
  boxes : Array[Box],
  targets : Array[Target],
) -> Level {
  let root_space : Space = {
    width,
    height,
    openings: closed_space_openings(),
    boxes,
    targets,
  }
  make_space_level(id, name, description, 0, { space: 0, pos: player_start, }, [
    root_space,
  ])
}

///|
fn clamp_position_to_space(space : Space, pos : Position) -> Position {
  {
    x: @cmp.maximum(0, @cmp.minimum(space.width - 1, pos.x)),
    y: @cmp.maximum(0, @cmp.minimum(space.height - 1, pos.y)),
  }
}

///|
fn clamp_openings(
  openings : SpaceOpenings,
  width : Int32,
  height : Int32,
) -> SpaceOpenings {
  {
    top: clamp_opening(openings.top, width),
    right: clamp_opening(openings.right, height),
    bottom: clamp_opening(openings.bottom, width),
    left: clamp_opening(openings.left, height),
  }
}

///|
fn shift_insert(pos : Int32, threshold : Int32) -> Int32 {
  if pos >= threshold {
    pos + 1
  } else {
    pos
  }
}

///|
fn shift_delete(pos : Int32, threshold : Int32) -> Int32 {
  if pos > threshold {
    pos - 1
  } else {
    pos
  }
}

///|
fn openings_after_insert(
  openings : SpaceOpenings,
  axis : Dim,
  threshold : Int32,
) -> SpaceOpenings {
  match axis {
    X =>
      {
        ..openings,
        top: openings.top.map(value => {
          ..value,
          offset: shift_insert(value.offset, threshold),
        }),
        bottom: openings.bottom.map(value => {
          ..value,
          offset: shift_insert(value.offset, threshold),
        }),
      }
    Y =>
      {
        ..openings,
        right: openings.right.map(value => {
          ..value,
          offset: shift_insert(value.offset, threshold),
        }),
        left: openings.left.map(value => {
          ..value,
          offset: shift_insert(value.offset, threshold),
        }),
      }
  }
}

///|
fn openings_after_delete(
  openings : SpaceOpenings,
  axis : Dim,
  index : Int32,
) -> SpaceOpenings {
  match axis {
    X =>
      {
        ..openings,
        top: match openings.top {
          Some(value) if value.offset == index => None
          Some(value) =>
            Some({ ..value, offset: shift_delete(value.offset, index), })
          None => None
        },
        bottom: match openings.bottom {
          Some(value) if value.offset == index => None
          Some(value) =>
            Some({ ..value, offset: shift_delete(value.offset, index), })
          None => None
        },
      }
    Y =>
      {
        ..openings,
        right: match openings.right {
          Some(value) if value.offset == index => None
          Some(value) =>
            Some({ ..value, offset: shift_delete(value.offset, index), })
          None => None
        },
        left: match openings.left {
          Some(value) if value.offset == index => None
          Some(value) =>
            Some({ ..value, offset: shift_delete(value.offset, index), })
          None => None
        },
      }
  }
}

///|
fn sync_space(
  level : Level,
  space_id : Int32,
  space : Space,
  player_start_loc~ : LocatedPosition = level.playerStartLoc,
) -> Level {
  guard space_id >= 0 && space_id < level.spaces.length() else { return level }
  let spaces = level.spaces.copy()
  let next_space = {
    ..space,
    openings: clamp_openings(space.openings, space.width, space.height),
  }
  spaces.set(space_id, next_space)
  let player_start_loc = if player_start_loc.space == space_id {
    {
      ..player_start_loc,
      pos: clamp_position_to_space(next_space, player_start_loc.pos),
    }
  } else {
    player_start_loc
  }
  let root = spaces[level.rootSpace]
  {
    ..level,
    width: root.width,
    height: root.height,
    playerStart: if player_start_loc.space == level.rootSpace {
      player_start_loc.pos
    } else {
      level.playerStart
    },
    playerStartLoc: player_start_loc,
    boxes: root.boxes,
    targets: root.targets,
    spaces,
  }
}

///|
pub fn Level::new_level() -> Level {
  let id = counter.val
  counter.val = counter.val + 1
  make_space_level(
    id,
    "New Level",
    "Description",
    0,
    { space: 0, pos: { x: 1, y: 1, }, },
    [
      {
        width: 8,
        height: 8,
        openings: closed_space_openings(),
        boxes: [],
        targets: [],
      },
    ],
  )
}

///|
#derive(Eq)
pub(all) enum Dim {
  X
  Y
}

///|
pub fn[T] Dim::run(dim : Dim, x : T, y : T) -> T {
  match dim {
    X => x
    Y => y
  }
}

///|
pub fn Level::space_count(level : Level) -> Int32 {
  level.spaces.length()
}

///|
pub fn Level::add_space(level : Level) -> Level {
  let spaces = level.spaces.copy()
  spaces.push(default_space())
  { ..level, spaces, }
}

///|
pub fn Level::resize_space(
  level : Level,
  space_id : Int32,
  dim : Dim,
  val : Int32,
) -> Level {
  guard space_id >= 0 && space_id < level.spaces.length() else { return level }
  let v = @cmp.maximum(3, @cmp.minimum(MAX_SIZE, val))
  let space = level.spaces[space_id]
  let square = level.space_is_box(space_id)
  let width = if square { v } else { dim.run(v, space.width) }
  let height = if square { v } else { dim.run(space.height, v) }
  let within = (pos : Position) => pos.x < width && pos.y < height
  sync_space(level, space_id, {
    ..space,
    width,
    height,
    boxes: space.boxes.filter(box => within(box.position)),
    targets: space.targets.filter(target => within(target.position)),
  })
}

///|
pub fn Level::resize_level(level : Level, dim : Dim, val : Int32) -> Level {
  Level::resize_space(level, level.rootSpace, dim, val)
}

///|
fn insert_space_grid_axis(
  level : Level,
  space_id : Int32,
  axis : Dim,
  offset : Int32,
) -> Level {
  guard space_id >= 0 && space_id < level.spaces.length() else { return level }
  let space = level.spaces[space_id]
  let player = if level.playerStartLoc.space == space_id {
    level.playerStartLoc.pos
  } else {
    { x: 0, y: 0, }
  }
  let threshold = axis.run(player.x + offset, player.y + offset)
  guard !axis.run(space.width >= MAX_SIZE, space.height >= MAX_SIZE) else {
    level
  }
  let boxes = space.boxes.map(box => {
    ..box,
    position: {
      x: axis.run(shift_insert(box.position.x, threshold), box.position.x),
      y: axis.run(box.position.y, shift_insert(box.position.y, threshold)),
    },
  })
  let targets = space.targets.map(target => {
    ..target,
    position: {
      x: axis.run(shift_insert(target.position.x, threshold), target.position.x),
      y: axis.run(target.position.y, shift_insert(target.position.y, threshold)),
    },
  })
  let next_player = if level.playerStartLoc.space == space_id {
    if offset == 0 {
      {
        ..level.playerStartLoc,
        pos: axis.run({ x: player.x + 1, y: player.y, }, {
          x: player.x,
          y: player.y + 1,
        }),
      }
    } else {
      level.playerStartLoc
    }
  } else {
    level.playerStartLoc
  }
  sync_space(
    level,
    space_id,
    {
      width: axis.run(space.width + 1, space.width),
      height: axis.run(space.height, space.height + 1),
      openings: openings_after_insert(space.openings, axis, threshold),
      boxes,
      targets,
    },
    player_start_loc=next_player,
  )
}

///|
pub fn Level::insert_space_grid(
  level : Level,
  space_id : Int32,
  axis : Dim,
  offset : Int32,
) -> Level {
  let next = insert_space_grid_axis(level, space_id, axis, offset)
  if level.space_is_box(space_id) && !physical_equal(next, level) {
    insert_space_grid_axis(next, space_id, axis.run(Y, X), offset)
  } else {
    next
  }
}

///|
pub fn Level::insert_grid(level : Level, axis : Dim, offset : Int32) -> Level {
  Level::insert_space_grid(level, level.rootSpace, axis, offset)
}

///|
fn delete_space_grid_axis(level : Level, space_id : Int32, axis : Dim) -> Level {
  guard space_id >= 0 && space_id < level.spaces.length() else { return level }
  let space = level.spaces[space_id]
  let player = if level.playerStartLoc.space == space_id {
    level.playerStartLoc.pos
  } else {
    { x: 0, y: 0, }
  }
  let index = axis.run(player.x, player.y)
  let max = axis.run(space.width - 1, space.height - 1)
  guard max >= 3 else { level }
  let should_keep = (pos : Position) => axis.run(pos.x != index, pos.y != index)
  let shift = (pos : Position) => {
    match axis {
      X if pos.x > index => { x: pos.x - 1, y: pos.y, }
      Y if pos.y > index => { x: pos.x, y: pos.y - 1, }
      _ => pos
    }
  }
  let boxes = space.boxes
    .filter(b => should_keep(b.position))
    .map(b => { ..b, position: shift(b.position), })
  let targets = space.targets
    .filter(t => should_keep(t.position))
    .map(t => { ..t, position: shift(t.position), })
  let next_player = if level.playerStartLoc.space == space_id {
    {
      ..level.playerStartLoc,
      pos: match axis {
        X if player.x == max - 1 || player.x > index =>
          { x: player.x - 1, y: player.y, }
        Y if player.y == max - 1 || player.y > index =>
          { x: player.x, y: player.y - 1, }
        _ => player
      },
    }
  } else {
    level.playerStartLoc
  }
  sync_space(
    level,
    space_id,
    {
      width: axis.run(space.width - 1, space.width),
      height: axis.run(space.height, space.height - 1),
      openings: openings_after_delete(space.openings, axis, index),
      boxes,
      targets,
    },
    player_start_loc=next_player,
  )
}

///|
pub fn Level::delete_space_grid(
  level : Level,
  space_id : Int32,
  axis : Dim,
) -> Level {
  let next = delete_space_grid_axis(level, space_id, axis)
  if level.space_is_box(space_id) && !physical_equal(next, level) {
    delete_space_grid_axis(next, space_id, axis.run(Y, X))
  } else {
    next
  }
}

///|
pub fn Level::delete_grid(level : Level, axis : Dim) -> Level {
  Level::delete_space_grid(level, level.rootSpace, axis)
}

///|
pub fn Level::set_space_opening(
  level : Level,
  space_id : Int32,
  side : SpaceSide,
  value : SpaceOpening?,
) -> Level {
  guard space_id >= 0 && space_id < level.spaces.length() else { return level }
  let space = level.spaces[space_id]
  let openings = match side {
    TopSide => { ..space.openings, top: value, }
    RightSide => { ..space.openings, right: value, }
    BottomSide => { ..space.openings, bottom: value, }
    LeftSide => { ..space.openings, left: value, }
  }
  sync_space(level, space_id, { ..space, openings, })
}

///|
pub fn Level::update_space_cell(
  level : Level,
  space_id : Int32,
  pos : Position,
  tool : Tool,
  selected_piece : EntityKind,
) -> Level {
  guard space_id >= 0 && space_id < level.spaces.length() else { return level }
  let space = level.spaces[space_id]
  match tool {
    Player =>
      sync_space(level, space_id, space, player_start_loc={
        space: space_id,
        pos,
      })
    Box => {
      let boxes = space.boxes.filter(b => b.position != pos)
      boxes.push({
        id: "box_\{space_id}_\{pos.x}_\{pos.y}",
        kind: selected_piece,
        position: pos,
      })
      let next = sync_space(level, space_id, { ..space, boxes, })
      if selected_piece is SpaceBox(_) {
        next.normalize_space_boxes()
      } else {
        next
      }
    }
    WallTool => {
      let boxes = space.boxes.filter(b => b.position != pos)
      if boxes.length() == space.boxes.length() {
        boxes.push({ id: "box_\{pos.x}_\{pos.y}", kind: Wall, position: pos, })
      }
      sync_space(level, space_id, { ..space, boxes, })
    }
    Eraser => {
      let new_boxes = space.boxes.filter(b => b.position != pos)
      let new_targets = space.targets.filter(t => t.position != pos)
      sync_space(level, space_id, {
        ..space,
        boxes: new_boxes,
        targets: new_targets,
      })
    }
    Target => {
      let id = space.targets
        .search_by(target => target.position == pos)
        .map(index => space.targets[index].id)
        .unwrap_or("target_\{space_id}_\{pos.x}_\{pos.y}")
      let targets = space.targets.filter(t => t.position != pos)
      targets.push({ id, position: pos, requiredKind: Some(selected_piece), })
      sync_space(level, space_id, { ..space, targets, })
    }
  }
}

///|
pub fn Level::update_cell(
  level : Level,
  pos : Position,
  tool : Tool,
  selected_piece : EntityKind,
) -> Level {
  Level::update_space_cell(level, level.rootSpace, pos, tool, selected_piece)
}

///|
pub fn save_level(level : Level) -> String {
  @json.to_json(level).stringify()
}

///|
pub fn load_level(data : String) -> Level? {
  let level : Level = @json.from_json(@json.parse(data)) catch {
    _ => return None
  }
  Some(level.normalize_space_boxes())
}
