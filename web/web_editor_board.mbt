///|
priv struct EditorCellPlan {
  pos : Position
  className : String
  children : Array[@html.Html]
}

///|
fn derive_editor_cell_plans(
  editor : EditorModel,
  dark : Bool,
) -> (Int32, Int32, Array[EditorCellPlan]) {
  let level = editor.level
  let space_id = editor_space_id(editor)
  let space = editor_space(editor)
  let parameter_box = level
    .room_abstraction(space_id)
    .bind(abstraction => abstraction.parameterBoxId)
  let width = space.width
  let height = space.height
  let player = if level.playerStartLoc.space == space_id {
    Some(level.playerStartLoc.pos)
  } else {
    None
  }
  let boxes = space.boxes
  let targets = space.targets
  let lookup = build_board_lookup(width, height, boxes, targets)
  let plans : Array[EditorCellPlan] = []
  for y in 0..<height {
    for x in 0..<width {
      let pos : Position = { x, y, }
      let target = find_target_at(width, targets, lookup, pos)
      let box = find_box_at(width, boxes, lookup, pos)
      let is_player = match player {
        Some(player_pos) => player_pos == pos
        None => false
      }
      let is_wall = match box {
        Some(b) => is_wall_kind(b.kind)
        None => false
      }
      let cell_children : Array[@html.Html] = []
      match target {
        Some(t) if box is None && !is_player =>
          match t.requiredKind {
            Some(kind) =>
              cell_children.push(
                @html.div(
                  class="board-target-preview pointer-events-none",
                  entity_badge(kind, compact=true),
                ),
              )
            None => ()
          }
        _ => ()
      }
      match box {
        Some(b) =>
          if is_wall {
            cell_children.push(
              @html.div(
                class=wall_class(width, height, boxes, lookup, pos),
                empty_children,
              ),
            )
          } else {
            let thumbnail = match b.kind {
              SpaceBox(index) =>
                level_space_thumbnail_view(editor.level, index, 1, dark)
              _ => None
            }
            cell_children.push(
              @html.div(
                class=crate_class(b.kind, false),
                compact_entity_view(
                  b.kind,
                  dark,
                  thumbnail~,
                  parameter=parameter_box == Some(b.id),
                ),
              ),
            )
          }
        None => ()
      }
      if is_player {
        cell_children.push(
          @html.div(class="player-marker", player_texture_view(dark)),
        )
      }
      let class_name = "cursor-pointer hover:ring-1 hover:ring-stone-500/60 " +
        board_cell_class(target, is_wall)
      plans.push({ pos, className: class_name, children: cell_children, })
    }
  }
  (width, height, plans)
}

///|
fn editor_cell_view(
  dispatch : @rabbita.Emit[AppMsg],
  plan : EditorCellPlan,
) -> @html.Html {
  let attrs = @html.Attrs::build().on_click(_ => {
    dispatch(EditorApplyCell(plan.pos))
  })
  @html.div(class=plan.className, attrs~, plan.children)
}

///|
fn editor_grid_view(
  editor : EditorModel,
  dispatch : @rabbita.Emit[AppMsg],
  dark~ : Bool,
  fit~ : BoardFit? = None,
) -> @html.Html {
  let (width, height, plans) = derive_editor_cell_plans(editor, dark)
  let cells = plans.map(plan => editor_cell_view(dispatch, plan))
  board_grid_shell_with_size(
    width,
    height,
    board_surface_grid(width, height, cells),
    fit~,
  )
}
