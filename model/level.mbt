///|
let counter : Ref[Int] = @ref.new(10000)

///|
const MAX_SIZE = 30

///|
pub fn Level::new_level() -> Level {
  let id = counter.val
  counter.val = counter.val + 1
  {
    id,
    name: "New Level",
    description: "Description",
    width: 8,
    height: 8,
    playerStart: { x: 1, y: 1 },
    boxes: [],
    targets: [],
  }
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
pub fn mk_X() -> Dim {
  Dim::X
}

///|
pub fn mk_Y() -> Dim {
  Dim::Y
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
  {
    ..level,
    width: dim.run(v, level.width),
    height: dim.run(level.height, v),
    boxes,
    targets,
    playerStart,
  }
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
  {
    ..level,
    width: axis.run(level.width + 1, level.width),
    height: axis.run(level.height, level.height + 1),
    boxes,
    targets,
    playerStart: pos,
  }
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
  {
    ..level,
    width: axis.run(level.width - 1, level.width),
    height: axis.run(level.height, level.height - 1),
    boxes,
    targets,
    playerStart,
  }
}

///|
pub fn Level::update_cell(
  level : Level,
  pos : Position,
  tool : Tool,
  selected_kind : Kind,
) -> Level {
  match tool {
    Player => { ..level, playerStart: pos }
    Box => {
      let boxes = level.boxes.filter(b => b.position != pos)
      boxes.push({
        id: "box_\{pos.x}_\{pos.y}",
        kind: selected_kind,
        position: pos,
      })
      { ..level, boxes, }
    }
    WallTool => {
      // if the grid is already a wall, remove it, otherwise replace it with a wall
      let boxes = level.boxes.filter(b => b.position != pos)
      if boxes.length() == level.boxes.length() {
        boxes.push({ id: "box_\{pos.x}_\{pos.y}", kind: Wall, position: pos })
      }
      { ..level, boxes, }
    }
    Eraser => {
      let new_boxes = level.boxes.filter(b => b.position != pos)
      let new_targets = level.targets.filter(t => t.position != pos)
      { ..level, boxes: new_boxes, targets: new_targets }
    }
    Target => {
      let targets = level.targets.filter(t => t.position != pos)
      targets.push({
        id: "target_\{pos.x}_\{pos.y}",
        position: pos,
        requiredKind: Some(selected_kind),
      })
      { ..level, targets, }
    }
  }
}

///|
pub fn mk_atom(name : String) -> Kind {
  Atom(name)
}

///|
pub fn mk_pi1() -> Kind {
  Pi1
}

///|
pub fn mk_pi2() -> Kind {
  Pi2
}

///|
pub fn mk_and(left : Kind, right : Kind) -> Kind {
  And(left, right)
}

///|
pub fn mk_implication(left : Kind, right : Kind) -> Kind {
  Implication(left, right)
}

///|
pub fn mk_neg(inner : Kind) -> Kind {
  Neg(inner)
}

///|
pub fn mk_wall() -> Kind {
  Wall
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
