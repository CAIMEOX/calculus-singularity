///|
fn boxes_reference_space(boxes : Array[Box], space_id : Int32) -> Bool {
  boxes.any(box => box.kind is SpaceBox(child) && child == space_id)
}

///|
/// A room uses a square grid whenever a SpaceBox points to it.
pub fn Level::space_is_box(level : Level, space_id : Int32) -> Bool {
  level.spaces.any(space => boxes_reference_space(space.boxes, space_id))
}

///|
fn square_room(space : Space) -> Space {
  let side = @cmp.maximum(space.width, space.height)
  let boxes = space.boxes.copy()
  // Extend the old edge with walls, leaving a route to its existing doorway.
  if space.width < side {
    for y in 0..<side {
      if space.openings.right is Some(door) && door.offset == y {
        continue
      }
      for x in space.width..<side {
        boxes.push(wall_box("square_pad_\{x}_\{y}", x, y))
      }
    }
  } else {
    for x in 0..<side {
      if space.openings.bottom is Some(door) && door.offset == x {
        continue
      }
      for y in space.height..<side {
        boxes.push(wall_box("square_pad_\{x}_\{y}", x, y))
      }
    }
  }
  { ..space, width: side, height: side, boxes, }
}

///|
/// Pads rectangular rooms from existing levels while preserving their cell coordinates.
pub fn Level::normalize_space_boxes(level : Level) -> Level {
  let spaces = level.spaces.copy()
  let mut changed = false
  for id, space in level.spaces {
    if space.width != space.height && level.space_is_box(id) {
      spaces[id] = square_room(space)
      changed = true
    }
  }
  guard changed else { return level }
  let root = spaces[level.rootSpace]
  {
    ..level,
    width: root.width,
    height: root.height,
    boxes: root.boxes,
    spaces,
  }
}
