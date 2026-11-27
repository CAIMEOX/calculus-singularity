///|
priv struct BoardLookup {
  boxesByCell : Array[Int32]
  targetsByCell : Array[Int32]
}

///|
fn board_cell_index(width : Int32, pos : Position) -> Int32 {
  pos.y * width + pos.x
}

///|
fn build_board_lookup(
  width : Int32,
  height : Int32,
  boxes : Array[Box],
  targets : Array[Target],
) -> BoardLookup {
  let cell_count = width * height
  let boxes_by_cell = Array::make(cell_count, -1)
  let targets_by_cell = Array::make(cell_count, -1)
  boxes.eachi((index, box) => {
    boxes_by_cell.set(board_cell_index(width, box.position), index)
  })
  targets.eachi((index, target) => {
    targets_by_cell.set(board_cell_index(width, target.position), index)
  })
  { boxesByCell: boxes_by_cell, targetsByCell: targets_by_cell, }
}

///|
fn find_box_at(
  width : Int32,
  boxes : Array[Box],
  lookup : BoardLookup,
  pos : Position,
) -> Box? {
  let index = lookup.boxesByCell[board_cell_index(width, pos)]
  if index >= 0 {
    Some(boxes[index])
  } else {
    None
  }
}

///|
fn find_target_at(
  width : Int32,
  targets : Array[Target],
  lookup : BoardLookup,
  pos : Position,
) -> Target? {
  let index = lookup.targetsByCell[board_cell_index(width, pos)]
  if index >= 0 {
    Some(targets[index])
  } else {
    None
  }
}

///|
fn cell_floor_class(target : Target?) -> String {
  match target {
    Some(_) => "board-cell board-target"
    None => "board-cell board-floor"
  }
}

///|
fn has_wall_at(
  width : Int32,
  height : Int32,
  boxes : Array[Box],
  lookup : BoardLookup,
  x : Int32,
  y : Int32,
) -> Bool {
  guard x >= 0 && x < width && y >= 0 && y < height else { return false }
  match find_box_at(width, boxes, lookup, { x, y, }) {
    Some(box) => is_wall_kind(box.kind)
    None => false
  }
}

///|
fn wall_class(
  width : Int32,
  height : Int32,
  boxes : Array[Box],
  lookup : BoardLookup,
  pos : Position,
) -> String {
  let join_top = if has_wall_at(width, height, boxes, lookup, pos.x, pos.y - 1) {
    " board-wall--join-top"
  } else {
    ""
  }
  let join_right = if has_wall_at(
      width,
      height,
      boxes,
      lookup,
      pos.x + 1,
      pos.y,
    ) {
    " board-wall--join-right"
  } else {
    ""
  }
  let join_bottom = if has_wall_at(
      width,
      height,
      boxes,
      lookup,
      pos.x,
      pos.y + 1,
    ) {
    " board-wall--join-bottom"
  } else {
    ""
  }
  let join_left = if has_wall_at(width, height, boxes, lookup, pos.x - 1, pos.y) {
    " board-wall--join-left"
  } else {
    ""
  }
  "board-wall\{join_top}\{join_right}\{join_bottom}\{join_left}"
}

///|
fn board_cell_class(target : Target?, is_wall : Bool) -> String {
  let wall_host = if is_wall { " board-cell--wall-host" } else { "" }
  "\{cell_floor_class(target)}\{wall_host}"
}

///|
fn play_goal_marker(
  target : Target,
  dispatch : @rabbita.Emit[AppMsg],
  interactive : Bool,
) -> @html.Html {
  let symbol = match target.requiredKind {
    Some(kind) => entity_badge(kind, compact=true)
    None => @html.span(class="board-target-preview--open", "⊙")
  }
  if interactive {
    let inspection = InspectGoal(target.id)
    @html.button(
      class="board-target-preview play-goal-trigger",
      type_="button",
      attrs=play_inspection_attrs(
        dispatch,
        inspection,
        "Goal · \{goal_label(target)}",
      ),
      on_click=dispatch(ToggleBoardPin(inspection)),
      symbol,
    )
  } else {
    @html.div(class="board-target-preview pointer-events-none", symbol)
  }
}

///|
fn board_surface_view(
  room : Space,
  lookup : BoardLookup,
  dispatch : @rabbita.Emit[AppMsg],
  interactive : Bool,
) -> @html.Html {
  let { width, height, boxes, targets, .. } = room
  let cells : Array[@html.Html] = []
  let walls : Array[Position] = []
  for y in 0..<height {
    for x in 0..<width {
      let pos : Position = { x, y, }
      let target = find_target_at(width, targets, lookup, pos)
      let box = find_box_at(width, boxes, lookup, pos)
      if box is Some({ kind: Wall, .. }) {
        walls.push(pos)
        cells.push(@html.div(class="board-cell", empty_children))
        continue
      }
      let cell_children : Array[@html.Html] = []
      if target is Some(target) && box is None {
        cell_children.push(play_goal_marker(target, dispatch, interactive))
      }
      let goal_state = match (target, box) {
        (Some(target), Some(box)) =>
          if target.accepts(box.kind) {
            " play-goal--met"
          } else {
            " play-goal--blocked"
          }
        _ => ""
      }
      let classes = "\{cell_floor_class(target)}\{goal_state}"
      cells.push(@html.div(class=classes, cell_children))
    }
  }
  cells.push(play_wall_view(room, lookup, walls))
  board_surface_grid(width, height, cells)
}

///|
fn board_surface_grid(
  width : Int32,
  height : Int32,
  cells : Array[@html.Html],
) -> @html.Html {
  @html.div(
    class="grid h-full w-full gap-px",
    style=[
      "grid-template-columns: repeat(\{width}, minmax(0, 1fr));",
      "grid-template-rows: repeat(\{height}, minmax(0, 1fr));",
    ],
    cells,
  )
}

///|
fn board_grid_shell_with_size(
  width : Int32,
  height : Int32,
  surface : @html.Html,
  overlay~ : @html.Html? = None,
  fit~ : BoardFit? = None,
  frameless~ : Bool = false,
) -> @html.Html {
  let (shell_class, shell_style) = match fit {
    Some(size) =>
      (
        "board-grid-shell mx-auto",
        ["width: \{size.width}px;", "height: \{size.height}px;"],
      )
    None =>
      (
        "board-grid-shell mx-auto w-full max-w-[920px] xl:max-w-[960px]",
        ["aspect-ratio: \{width} / \{height};"],
      )
  }
  let shell_children = [surface]
  match overlay {
    Some(view) => shell_children.push(view)
    None => ()
  }
  let shell = @html.div(class=shell_class, style=shell_style, shell_children)
  if frameless {
    shell
  } else {
    @html.div(class="game-grid-frame p-4 md:p-6", [shell])
  }
}
