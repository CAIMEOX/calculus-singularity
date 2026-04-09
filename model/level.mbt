///|
let counter : Ref[Int] = @ref.new(10000)

///|
const MAX_SIZE = 30

///|
fn closed_space_openings() -> SpaceOpenings {
  { top: None, right: None, bottom: None, left: None }
}

///|
pub fn make_space_level(
  id : Int,
  name : String,
  description : String,
  root_space : Int,
  player_start : LocatedPosition,
  spaces : Array[Space],
) -> Level {
  let safe_root = if root_space >= 0 && root_space < spaces.length() {
    root_space
  } else {
    0
  }
  let root = spaces[safe_root]
  {
    id,
    name,
    description,
    width: root.width,
    height: root.height,
    playerStart: if player_start.space == safe_root {
      player_start.pos
    } else {
      { x: 0, y: 0 }
    },
    rootSpace: safe_root,
    playerStartLoc: player_start,
    boxes: root.boxes,
    targets: root.targets,
    spaces,
  }
}

///|
pub fn make_single_space_level(
  id : Int,
  name : String,
  description : String,
  width : Int,
  height : Int,
  player_start : Position,
  boxes : Array[Box],
  targets : Array[Target],
) -> Level {
  let root_space = {
    width,
    height,
    openings: closed_space_openings(),
    boxes,
    targets,
  }
  make_space_level(id, name, description, 0, { space: 0, pos: player_start }, [
    root_space,
  ])
}

///|
fn level_root_space(level : Level) -> Space {
  level.spaces[level.rootSpace]
}

///|
fn sync_root_space(
  level : Level,
  space : Space,
  player_start? : Position = level.playerStart,
) -> Level {
  let spaces = level.spaces.copy()
  if level.rootSpace >= 0 && level.rootSpace < spaces.length() {
    spaces.set(level.rootSpace, space)
  }
  {
    ..level,
    width: space.width,
    height: space.height,
    playerStart: player_start,
    playerStartLoc: { space: level.rootSpace, pos: player_start },
    boxes: space.boxes,
    targets: space.targets,
    spaces,
  }
}

///|
pub fn Level::new_level() -> Level {
  let id = counter.val
  counter.val = counter.val + 1
  make_single_space_level(
    id,
    "New Level",
    "Description",
    8,
    8,
    { x: 1, y: 1 },
    [],
    [],
  )
}

///|
pub(all) enum Dim {
  X
  Y
} derive(Eq)

///|
pub fn[T] Dim::run(dim : Dim, x : T, y : T) -> T {
  match dim {
    X => x
    Y => y
  }
}

///|
pub fn Level::resize_level(level : Level, dim : Dim, val : Int) -> Level {
  let v = @cmp.maximum(3, @cmp.minimum(MAX_SIZE, val))
  let mk_f = (pos : Position) => dim.run(pos.x < v, pos.y < v)
  let boxes = level.boxes.filter(x => mk_f(x.position))
  let targets = level.targets.filter(t => mk_f(t.position))
  let playerStart = match dim {
    X if level.playerStart.x >= v => { x: v - 1, y: level.playerStart.y }
    Y if level.playerStart.y >= v => { x: level.playerStart.x, y: v - 1 }
    _ => level.playerStart
  }
  let root = level_root_space(level)
  sync_root_space(
    level,
    {
      ..root,
      width: dim.run(v, level.width),
      height: dim.run(level.height, v),
      boxes,
      targets,
    },
    player_start=playerStart,
  )
}

///|
pub fn Level::insert_grid(level : Level, axis : Dim, offset : Int) -> Level {
  let p = level.playerStart
  let threshold = axis.run(p.x + offset, p.y + offset)
  let shift = (pos : Int, t : Int) => if pos >= t { pos + 1 } else { pos }
  guard !axis.run(level.width >= MAX_SIZE, level.height >= MAX_SIZE) else {
    level
  }
  let boxes = level.boxes.map(b => {
    ..b,
    position: {
      x: axis.run(shift(b.position.x, threshold), b.position.x),
      y: axis.run(b.position.y, shift(b.position.y, threshold)),
    },
  })
  let targets = level.targets.map(t => {
    ..t,
    position: {
      x: axis.run(shift(t.position.x, threshold), t.position.x),
      y: axis.run(t.position.y, shift(t.position.y, threshold)),
    },
  })
  let pos = if offset == 0 {
    axis.run({ x: p.x + 1, y: p.y }, { x: p.x, y: p.y + 1 })
  } else {
    p
  }
  let root = level_root_space(level)
  sync_root_space(
    level,
    {
      ..root,
      width: axis.run(level.width + 1, level.width),
      height: axis.run(level.height, level.height + 1),
      boxes,
      targets,
    },
    player_start=pos,
  )
}

///|
pub fn Level::delete_grid(level : Level, axis : Dim) -> Level {
  let p = level.playerStart
  let index = axis.run(p.x, p.y)
  let max = axis.run(level.width - 1, level.height - 1)
  guard max >= 3 else { level }
  let should_keep = (pos : Position) => axis.run(pos.x != index, pos.y != index)
  let shift = (pos : Position) => {
    match axis {
      X if pos.x > index => { x: pos.x - 1, y: pos.y }
      Y if pos.y > index => { x: pos.x, y: pos.y - 1 }
      _ => pos
    }
  }
  let boxes = level.boxes
    .filter(b => should_keep(b.position))
    .map(b => { ..b, position: shift(b.position) })
  let targets = level.targets
    .filter(t => should_keep(t.position))
    .map(t => { ..t, position: shift(t.position) })
  let playerStart = match axis {
    X if p.x == max - 1 || p.x > index => { x: p.x - 1, y: p.y }
    Y if p.y == max - 1 || p.y > index => { x: p.x, y: p.y - 1 }
    _ => p
  }
  let root = level_root_space(level)
  sync_root_space(
    level,
    {
      ..root,
      width: axis.run(level.width - 1, level.width),
      height: axis.run(level.height, level.height - 1),
      boxes,
      targets,
    },
    player_start=playerStart,
  )
}

///|
pub fn Level::update_cell(
  level : Level,
  pos : Position,
  tool : Tool,
  selected_piece : EntityKind,
) -> Level {
  match tool {
    Player => sync_root_space(level, level_root_space(level), player_start=pos)
    Box => {
      let boxes = level.boxes.filter(b => b.position != pos)
      boxes.push({
        id: "box_\{pos.x}_\{pos.y}",
        kind: selected_piece,
        position: pos,
      })
      let root = level_root_space(level)
      sync_root_space(level, { ..root, boxes, })
    }
    WallTool => {
      // if the grid is already a wall, remove it, otherwise replace it with a wall
      let boxes = level.boxes.filter(b => b.position != pos)
      if boxes.length() == level.boxes.length() {
        boxes.push({ id: "box_\{pos.x}_\{pos.y}", kind: Wall, position: pos })
      }
      let root = level_root_space(level)
      sync_root_space(level, { ..root, boxes, })
    }
    Eraser => {
      let new_boxes = level.boxes.filter(b => b.position != pos)
      let new_targets = level.targets.filter(t => t.position != pos)
      let root = level_root_space(level)
      sync_root_space(level, { ..root, boxes: new_boxes, targets: new_targets })
    }
    Target => {
      let targets = level.targets.filter(t => t.position != pos)
      targets.push({
        id: "target_\{pos.x}_\{pos.y}",
        position: pos,
        requiredKind: Some(selected_piece),
      })
      let root = level_root_space(level)
      sync_root_space(level, { ..root, targets, })
    }
  }
}

///|
pub fn save_level(level : Level) -> String {
  let json = level.to_json()
  json.stringify()
}

///|
pub fn load_level(data : String) -> Level? {
  Some(@json.from_json(@json.parse(data))) catch {
    _ => None
  }
}
