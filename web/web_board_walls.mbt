///|
const PLAY_WALL_BEVEL = 3

///|
fn wall_edge_trim(continues : Bool, diagonal_wall : Bool) -> Int32 {
  // Shorten the inner edge at a convex corner and extend it into a recess.
  if !continues {
    PLAY_WALL_BEVEL
  } else if diagonal_wall {
    -PLAY_WALL_BEVEL
  } else {
    0
  }
}

///|
fn play_wall_layer(class_name : String, path : StringBuilder) -> @html.Html {
  @html.div(
    class=class_name,
    style=["clip-path: path('\{path.to_string()}');"],
    empty_children,
  )
}

///|
fn play_wall_view(
  room : Space,
  lookup : BoardLookup,
  walls : Array[Position],
) -> @html.Html {
  guard !walls.is_empty() else { return @html.nothing }
  let wall_at = (x, y) => {
    has_wall_at(room.width, room.height, room.boxes, lookup, x, y)
  }
  let fill = StringBuilder()
  let faces = [
    (0, -1, "play-wall--top", StringBuilder()),
    (1, 0, "play-wall--right", StringBuilder()),
    (0, 1, "play-wall--bottom", StringBuilder()),
    (-1, 0, "play-wall--left", StringBuilder()),
  ]
  let half = ROOM_CELL_SIZE / 2
  for { x, y, } in walls {
    let left = x * ROOM_CELL_SIZE
    let top = y * ROOM_CELL_SIZE
    fill.write_string(
      "M\{left} \{top} h\{ROOM_CELL_SIZE} v\{ROOM_CELL_SIZE} H\{left} Z ",
    )
    for (normal_x, normal_y, _, path) in faces {
      let outside_x = x + normal_x
      let outside_y = y + normal_y
      if wall_at(outside_x, outside_y) {
        continue
      }
      // Trace the exposed face clockwise, with its inner edge turned at each end.
      let tangent_x = -normal_y
      let tangent_y = normal_x
      let start_trim = wall_edge_trim(
        wall_at(x - tangent_x, y - tangent_y),
        wall_at(outside_x - tangent_x, outside_y - tangent_y),
      )
      let end_trim = wall_edge_trim(
        wall_at(x + tangent_x, y + tangent_y),
        wall_at(outside_x + tangent_x, outside_y + tangent_y),
      )
      let start_x = left + (1 + normal_x - tangent_x) * half
      let start_y = top + (1 + normal_y - tangent_y) * half
      let end_x = left + (1 + normal_x + tangent_x) * half
      let end_y = top + (1 + normal_y + tangent_y) * half
      let inset_x = normal_x * PLAY_WALL_BEVEL
      let inset_y = normal_y * PLAY_WALL_BEVEL
      let inner_start_x = start_x - inset_x + tangent_x * start_trim
      let inner_start_y = start_y - inset_y + tangent_y * start_trim
      let inner_end_x = end_x - inset_x - tangent_x * end_trim
      let inner_end_y = end_y - inset_y - tangent_y * end_trim
      path.write_string(
        "M\{start_x} \{start_y} L\{end_x} \{end_y} L\{inner_end_x} \{inner_end_y} L\{inner_start_x} \{inner_start_y} Z ",
      )
    }
  }
  let layers = [play_wall_layer("play-wall", fill)]
  for (_, _, class_name, path) in faces {
    layers.push(play_wall_layer("play-wall \{class_name}", path))
  }
  @html.div(class="absolute inset-0 pointer-events-none", layers)
}
