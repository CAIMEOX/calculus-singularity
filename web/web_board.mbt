///|
let empty_children : Array[@html.Html] = []

///|
priv struct BoardLookup {
  boxesByCell : Array[Int]
  targetsByCell : Array[Int]
}

///|
priv struct SpaceThumbnail {
  width : Int
  height : Int
  boxes : Array[Box]
  targets : Array[Target]
  player : Position?
}

///|
fn level_space_thumbnail(level : Level, space_id : Int) -> SpaceThumbnail? {
  if space_id >= 0 && space_id < level.spaces.length() {
    let space = level.spaces[space_id]
    Some({
      width: space.width,
      height: space.height,
      boxes: space.boxes,
      targets: space.targets,
      player: if level.playerStartLoc.space == space_id {
        Some(level.playerStartLoc.pos)
      } else {
        None
      },
    })
  } else {
    None
  }
}

///|
fn model_space_thumbnail(game : GameModel, space_id : Int) -> SpaceThumbnail? {
  match model_space(game, space_id) {
    Some(space) =>
      Some({
        width: space.width,
        height: space.height,
        boxes: space.boxes,
        targets: space.targets,
        player: model_space_player(game, space_id),
      })
    None => None
  }
}

///|
fn level_space_thumbnail_view(
  level : Level,
  space_id : Int,
  depth : Int,
) -> @html.Html? {
  match level_space_thumbnail(level, space_id) {
    Some(thumbnail) => {
      let nested_views : Map[Int, @html.Html] = {}
      if depth > 0 {
        for box in thumbnail.boxes {
          match box.kind {
            SpaceBox(child_space) if child_space != space_id =>
              if nested_views.get(child_space) is None {
                match level_space_thumbnail_view(level, child_space, depth - 1) {
                  Some(view) => nested_views[child_space] = view
                  None => ()
                }
              }
            _ => ()
          }
        }
      }
      Some(
        render_space_thumbnail(
          space_id,
          thumbnail,
          nested_views~,
        ),
      )
    }
    None => None
  }
}

///|
fn model_space_thumbnail_view(
  game : GameModel,
  space_id : Int,
  depth : Int,
) -> @html.Html? {
  match model_space_thumbnail(game, space_id) {
    Some(thumbnail) => {
      let nested_views : Map[Int, @html.Html] = {}
      if depth > 0 {
        for box in thumbnail.boxes {
          match box.kind {
            SpaceBox(child_space) if child_space != space_id =>
              if nested_views.get(child_space) is None {
                match model_space_thumbnail_view(game, child_space, depth - 1) {
                  Some(view) => nested_views[child_space] = view
                  None => ()
                }
              }
            _ => ()
          }
        }
      }
      Some(
        render_space_thumbnail(
          space_id,
          thumbnail,
          nested_views~,
        ),
      )
    }
    None => None
  }
}

///|
fn entity_badge(kind : EntityKind, compact? : Bool = false) -> @html.Html {
  if compact {
    @html.span(class=entity_symbol_class(kind), entity_symbol(kind))
  } else {
    @html.span(class=entity_pill_class(kind), entity_text(kind))
  }
}

///|
fn entity_symbol(kind : EntityKind) -> String {
  match kind {
    Wall => ""
    Term(Atom(name)) => name
    Term(Implication(_, _)) => "→"
    Term(And(_, _)) => "∧"
    Term(Or(_, _)) => "∨"
    Term(Neg(_)) => "¬"
    Token(Pi1) => "π₁"
    Token(Pi2) => "π₂"
    SpaceBox(index) => if index < 10 { "\{index}" } else { "S\{index}" }
  }
}

///|
fn formula_precedence(formula : Formula) -> Int {
  match formula {
    Implication(_, _) => 10
    Or(_, _) => 20
    And(_, _) => 30
    Neg(_) => 40
    _ => 50
  }
}

///|
fn maybe_wrap(text : String, formula : Formula, outer_prec : Int) -> String {
  if formula_precedence(formula) < outer_prec {
    "(\{text})"
  } else {
    text
  }
}

///|
fn formula_text_prec(formula : Formula, outer_prec : Int) -> String {
  match formula {
    Atom(name) => name
    Neg(inner) =>
      maybe_wrap("¬\{formula_text_prec(inner, 41)}", formula, outer_prec)
    Or(left, right) =>
      maybe_wrap(
        "\{formula_text_prec(left, 21)} ∨ \{formula_text_prec(right, 21)}",
        formula,
        outer_prec,
      )
    And(left, right) =>
      maybe_wrap(
        "\{formula_text_prec(left, 31)} ∧ \{formula_text_prec(right, 31)}",
        formula,
        outer_prec,
      )
    Implication(left, right) =>
      maybe_wrap(
        "\{formula_text_prec(left, 11)} → \{formula_text_prec(right, 11)}",
        formula,
        outer_prec,
      )
  }
}

///|
fn entity_text(kind : EntityKind) -> String {
  match kind {
    Wall => "Wall"
    Term(formula) => formula_text_prec(formula, 0)
    Token(Pi1) => "π₁"
    Token(Pi2) => "π₂"
    SpaceBox(index) => "Space \{index}"
  }
}

///|
fn entity_symbol_class(kind : EntityKind) -> String {
  let size_class = match kind {
    Term(Atom(name)) if name.length() > 1 => "board-kind-symbol--wide"
    Token(Pi1) | Token(Pi2) => "board-kind-symbol--wide"
    SpaceBox(index) if index >= 10 => "board-kind-symbol--wide"
    _ => "board-kind-symbol--single"
  }
  let tone_class = match kind {
    Wall => "board-kind-symbol--wall"
    Term(Atom(_)) => "board-kind-symbol--atom"
    Term(Implication(_, _)) => "board-kind-symbol--implication"
    Term(And(_, _)) => "board-kind-symbol--and"
    Term(Or(_, _)) => "board-kind-symbol--or"
    Term(Neg(_)) => "board-kind-symbol--neg"
    Token(Pi1) => "board-kind-symbol--pi1"
    Token(Pi2) => "board-kind-symbol--pi2"
    SpaceBox(_) => "board-kind-symbol--space"
  }
  "board-kind-symbol \{size_class} \{tone_class}"
}

///|
fn entity_pill_class(kind : EntityKind) -> String {
  let tone_class = match kind {
    Wall => "logic-kind-pill--wall"
    Term(Atom(_)) => "logic-kind-pill--atom"
    Term(Implication(_, _)) => "logic-kind-pill--implication"
    Term(And(_, _)) => "logic-kind-pill--and"
    Term(Or(_, _)) => "logic-kind-pill--or"
    Term(Neg(_)) => "logic-kind-pill--neg"
    Token(Pi1) => "logic-kind-pill--pi1"
    Token(Pi2) => "logic-kind-pill--pi2"
    SpaceBox(_) => "logic-kind-pill--space"
  }
  "logic-kind-pill \{tone_class}"
}

///|
fn space_thumb_cell_class(
  boxes : Array[Box],
  targets : Array[Target],
  pos : Position,
) -> String {
  let has_target = targets.search_by(target => target.position == pos)
    is Some(_)
  let box = boxes.search_by(box => box.position == pos)
  let floor_class = if has_target {
    "space-thumb-cell space-thumb-cell--target"
  } else {
    "space-thumb-cell space-thumb-cell--floor"
  }
  match box {
    Some(index) =>
      match boxes[index].kind {
        Wall => "\{floor_class} space-thumb-cell--wall"
        SpaceBox(_) => "\{floor_class} space-thumb-cell--nested"
        _ => "\{floor_class} space-thumb-cell--box"
      }
    None => floor_class
  }
}

fn render_space_thumbnail(
  index : Int,
  thumbnail : SpaceThumbnail,
  nested_views? : Map[Int, @html.Html] = {},
) -> @html.Html {
  let lookup = build_board_lookup(
    thumbnail.width,
    thumbnail.height,
    thumbnail.boxes,
    thumbnail.targets,
  )
  let cells : Array[@html.Html] = []
  for y in 0..<thumbnail.height {
    for x in 0..<thumbnail.width {
      let pos : Position = { x, y }
      let target = find_target_at(
        thumbnail.width,
        thumbnail.targets,
        lookup,
        pos,
      )
      let box = find_box_at(thumbnail.width, thumbnail.boxes, lookup, pos)
      let cell_children : Array[@html.Html] = []
      match target {
        Some(_) =>
          cell_children.push(
            @html.div(class="space-thumb-target-glow pointer-events-none", empty_children),
          )
        None => ()
      }
      match box {
        Some(b) =>
          match b.kind {
            Wall => ()
            SpaceBox(child_space) =>
              match nested_views.get(child_space) {
                Some(view) => cell_children.push(view)
                None =>
                  cell_children.push(
                    @html.div(class=space_thumb_piece_class(b.kind), [
                      @html.span(class="space-thumb-symbol", entity_symbol(b.kind)),
                    ]),
                  )
              }
            kind =>
              cell_children.push(
                @html.div(class=space_thumb_piece_class(kind), [
                  @html.span(class="space-thumb-symbol", entity_symbol(kind)),
                ]),
              )
          }
        None => ()
      }
      match thumbnail.player {
        Some(player_pos) if player_pos == pos =>
          cell_children.push(
            @html.div(class="space-thumb-piece space-thumb-piece--player", [
              @html.span(class="space-thumb-player-symbol", "λ"),
            ]),
          )
        _ => ()
      }
      cells.push(
        @html.div(
          class=space_thumb_cell_class(thumbnail.boxes, thumbnail.targets, pos),
          cell_children,
        ),
      )
    }
  }
  let _ = index
  @html.div(
    class="space-thumb-grid",
    style=[
      "grid-template-columns: repeat(\{thumbnail.width}, minmax(0, 1fr));",
      "grid-template-rows: repeat(\{thumbnail.height}, minmax(0, 1fr));",
    ],
    cells,
  )
}

///|
fn compact_entity_view(
  kind : EntityKind,
  thumbnail? : @html.Html? = None,
) -> @html.Html {
  match (kind, thumbnail) {
    (SpaceBox(_), Some(space_thumb)) => space_thumb
    _ => entity_badge(kind, compact=true)
  }
}

///|
fn entity_tone_class(kind : EntityKind) -> String {
  match kind {
    Term(Atom(_)) => "board-crate--atom"
    Term(Implication(_, _)) => "board-crate--implication"
    Term(And(_, _)) => "board-crate--and"
    Term(Or(_, _)) => "board-crate--or"
    Term(Neg(_)) => "board-crate--neg"
    Token(Pi1) => "board-crate--pi1"
    Token(Pi2) => "board-crate--pi2"
    SpaceBox(_) => "board-crate--space"
    Wall => "board-crate--wall"
  }
}

///|
fn crate_class(kind : EntityKind, hovered : Bool) -> String {
  let tone_class = entity_tone_class(kind)
  if hovered {
    "board-crate \{tone_class} board-crate--hover"
  } else {
    "board-crate \{tone_class}"
  }
}

///|
fn space_thumb_piece_class(kind : EntityKind) -> String {
  "space-thumb-piece \{entity_tone_class(kind)}"
}

///|
fn is_wall_kind(kind : EntityKind) -> Bool {
  match kind {
    Wall => true
    _ => false
  }
}

///|
fn notice_view(model : AppModel) -> @html.Html {
  match model.notice {
    None => @html.nothing
    Some(notice) => {
      let shell_class = match notice.tone {
        Success =>
          "pointer-events-none fixed right-4 top-4 z-50 w-[min(26rem,calc(100vw-2rem))] border border-emerald-200 bg-emerald-50 px-4 py-3 text-sm text-emerald-800 shadow-lg shadow-emerald-900/10"
        Error =>
          "pointer-events-none fixed right-4 top-4 z-50 w-[min(26rem,calc(100vw-2rem))] border border-rose-200 bg-rose-50 px-4 py-3 text-sm text-rose-800 shadow-lg shadow-rose-900/10"
      }
      @html.div(class=shell_class, @html.p(class="leading-6", notice.text))
    }
  }
}

///|
fn board_cell_index(width : Int, pos : Position) -> Int {
  pos.y * width + pos.x
}

///|
fn build_board_lookup(
  width : Int,
  height : Int,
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
  { boxesByCell: boxes_by_cell, targetsByCell: targets_by_cell }
}

///|
fn find_box_at(
  width : Int,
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
  width : Int,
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
  width : Int,
  height : Int,
  boxes : Array[Box],
  lookup : BoardLookup,
  x : Int,
  y : Int,
) -> Bool {
  guard x >= 0 && x < width && y >= 0 && y < height else { return false }
  match find_box_at(width, boxes, lookup, { x, y }) {
    Some(box) => is_wall_kind(box.kind)
    None => false
  }
}

///|
fn wall_class(
  width : Int,
  height : Int,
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
fn board_entity_translate(piece : BoardRenderPiece) -> String {
  "transform: translate(\{piece.translateX}%, \{piece.translateY}%);"
}

///|
fn board_entity_scale(piece : BoardRenderPiece) -> String {
  "transform: scale(\{piece.scaleX}, \{piece.scaleY});"
}

///|
fn board_ghost_transform(ghost : BoardRenderGhost) -> String {
  "transform: translate(\{ghost.translateX}%, \{ghost.translateY}%) scale(\{ghost.scaleX}, \{ghost.scaleY}); opacity: \{ghost.opacity};"
}

///|
fn board_entity_slot_style(piece : BoardRenderPiece) -> Array[String] {
  let z_index = if piece.isPlayer { 3 } else if piece.hovered { 2 } else { 1 }
  [
    "grid-column: \{piece.x + 1};",
    "grid-row: \{piece.y + 1};",
    "z-index: \{z_index};",
  ]
}

///|
fn board_ghost_slot_style(ghost : BoardRenderGhost) -> Array[String] {
  ["grid-column: \{ghost.x + 1};", "grid-row: \{ghost.y + 1};", "z-index: 2;"]
}

///|
fn board_entity_view(
  piece : BoardRenderPiece,
  dispatch : @rabbita.Dispatch[AppMsg],
  thumbnail? : @html.Html? = None,
) -> @html.Html {
  let translate_style = [board_entity_translate(piece)]
  let scale_style = [board_entity_scale(piece)]
  if piece.isPlayer {
    @html.div(
      class="board-entity-slot board-entity-slot--player",
      style=board_entity_slot_style(piece),
      [
        @html.div(
          class="board-entity-anchor board-entity-motion",
          style=translate_style,
          [
            @html.div(
              class="player-marker board-entity-scale",
              style=scale_style,
              @html.span(class="player-symbol", "λ"),
            ),
          ],
        ),
      ],
    )
  } else {
    let kind = match piece.kind {
      Some(kind) => kind
      None => Wall
    }
    let attrs = @html.Attrs::build()
      .on_mouseenter(_ => dispatch(SetHoveredBox(Some(piece.id))))
      .on_mouseleave(_ => dispatch(SetHoveredBox(None)))
    @html.div(class="board-entity-slot", style=board_entity_slot_style(piece), [
      @html.div(
        class="board-entity-anchor board-entity-motion",
        style=translate_style,
        [
          @html.div(
            class="\{crate_class(kind, piece.hovered)} board-entity-scale",
            style=scale_style,
            attrs~,
            compact_entity_view(kind, thumbnail~),
          ),
        ],
      ),
    ])
  }
}

///|
fn board_ghost_view(ghost : BoardRenderGhost) -> @html.Html {
  @html.div(
    class="board-entity-slot board-entity-slot--ghost",
    style=board_ghost_slot_style(ghost),
    [
      @html.div(
        class="\{crate_class(ghost.kind, false)} board-entity-motion board-merge-ghost",
        style=[board_ghost_transform(ghost)],
        entity_badge(ghost.kind, compact=true),
      ),
    ],
  )
}

///|
fn board_entity_layer(
  game : GameModel,
  hovered_box_id : String?,
  dispatch : @rabbita.Dispatch[AppMsg],
  motion : BoardMotion?,
  width : Int,
  height : Int,
  show_player? : Bool = true,
) -> @html.Html {
  let pieces : Map[String, @html.Html] = {}
  for piece in board_render_pieces(game, hovered_box_id, motion, show_player~) {
    let thumbnail = match piece.kind {
      Some(SpaceBox(index)) => model_space_thumbnail_view(game, index, 1)
      _ => None
    }
    pieces[piece.id] = board_entity_view(piece, dispatch, thumbnail~)
  }
  for ghost in merge_ghosts(motion) {
    pieces[ghost.id] = board_ghost_view(ghost)
  }
  for ghost in transfer_ghosts(motion) {
    pieces[ghost.id] = board_ghost_view(ghost)
  }
  @html.div(
    class="board-overlay-grid absolute inset-0 grid gap-px",
    style=[
      "grid-template-columns: repeat(\{width}, minmax(0, 1fr));",
      "grid-template-rows: repeat(\{height}, minmax(0, 1fr));",
    ],
    pieces,
  )
}

///|
fn board_grid_view(
  game : GameModel,
  hovered_box_id : String?,
  dispatch : @rabbita.Dispatch[AppMsg],
  fit? : BoardFit? = None,
  motion? : BoardMotion? = None,
  frameless? : Bool = false,
  show_player? : Bool = true,
) -> @html.Html {
  let width = model_width(game)
  let height = model_height(game)
  let boxes = model_boxes(game)
  let targets = model_targets(game)
  let lookup = build_board_lookup(width, height, boxes, targets)
  let cells : Array[@html.Html] = []
  for y in 0..<height {
    for x in 0..<width {
      let pos : Position = { x, y }
      let target = find_target_at(width, targets, lookup, pos)
      let box = find_box_at(width, boxes, lookup, pos)
      let is_wall = match box {
        Some(b) => is_wall_kind(b.kind)
        None => false
      }
      let cell_children : Array[@html.Html] = []
      match target {
        Some(t) if box is None =>
          match t.requiredKind {
            Some(kind) =>
              cell_children.push(
                @html.div(
                  class="board-target-preview pointer-events-none",
                  entity_badge(kind, compact=true),
                ),
              )
            None =>
              cell_children.push(
                @html.span(
                  class="board-target-preview board-target-preview--open pointer-events-none",
                  "⊙",
                ),
              )
          }
        _ => ()
      }
      match box {
        Some(_) =>
          if is_wall {
            cell_children.push(
              @html.div(
                class=wall_class(width, height, boxes, lookup, pos),
                empty_children,
              ),
            )
          }
        None => ()
      }
      cells.push(
        @html.div(class=board_cell_class(target, is_wall), cell_children),
      )
    }
  }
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
  let surface = @html.div(class=shell_class, style=shell_style, [
    @html.div(
      class="grid h-full w-full gap-px",
      style=[
        "grid-template-columns: repeat(\{width}, minmax(0, 1fr));",
        "grid-template-rows: repeat(\{height}, minmax(0, 1fr));",
      ],
      cells,
    ),
    board_entity_layer(
      game,
      hovered_box_id,
      dispatch,
      motion,
      width,
      height,
      show_player~,
    ),
  ])
  if frameless {
    surface
  } else {
    @html.div(class="game-grid-frame p-4 md:p-6", [surface])
  }
}

///|
fn board_sidebar_terms(
  game : GameModel,
  hovered_box_id : String?,
) -> @html.Html {
  let term_rows = model_boxes(game)
    .filter(box => !is_wall_kind(box.kind))
    .map(box => {
      let row_class = if hovered_box_id is Some(id) && id == box.id {
        "border border-blue-300/70 bg-blue-50/90 px-4 py-3 dark:border-blue-500/40 dark:bg-blue-950/30"
      } else {
        "border border-stone-200/80 bg-white/75 px-4 py-3 dark:border-stone-800 dark:bg-stone-950/50"
      }
      @html.div(
        class=row_class,
        @html.p(
          class="text-sm font-medium text-stone-900 dark:text-stone-100",
          entity_text(box.kind),
        ),
      )
    })
  if term_rows.length() == 0 {
    @html.div(
      class="border border-dashed border-stone-300/80 px-4 py-5 text-sm text-stone-500 dark:border-stone-700",
      "No terms in context.",
    )
  } else {
    @html.div(class="space-y-2", term_rows)
  }
}

///|
fn board_sidebar_goals(game : GameModel) -> @html.Html {
  if model_is_solved(game) {
    @html.div(
      class="border border-emerald-300/80 bg-emerald-50/90 px-4 py-4 text-sm font-semibold text-emerald-800",
      "Proof complete.",
    )
  } else {
    @html.div(
      class="space-y-2",
      model_targets(game).map(target => {
        let goal_text = match target.requiredKind {
          Some(kind) => entity_text(kind)
          None => "Any term"
        }
        @html.div(
          class="border border-stone-200/80 bg-white/75 px-4 py-3 text-sm text-stone-800 dark:border-stone-800 dark:bg-stone-950/50 dark:text-stone-100",
          goal_text,
        )
      }),
    )
  }
}

///|
fn editor_tool_label(tool : Tool) -> String {
  match tool {
    WallTool => "Wall"
    Player => "Player"
    Target => "Target"
    Box => "Box"
    Eraser => "Eraser"
  }
}

///|
fn editor_tool_symbol(tool : Tool) -> String {
  match tool {
    WallTool => "■"
    Player => "λ"
    Target => "◎"
    Box => "□"
    Eraser => "×"
  }
}

///|
fn editor_tool_button(
  dispatch : @rabbita.Dispatch[AppMsg],
  tool : Tool,
  current : Tool,
) -> @html.Html {
  let class_name = if tool == current {
    "flex aspect-square items-center justify-center border border-stone-900 bg-stone-900 text-2xl text-white dark:border-stone-100 dark:bg-stone-100 dark:text-stone-900"
  } else {
    "flex aspect-square items-center justify-center border border-stone-300/70 bg-white/70 text-2xl text-stone-700 transition hover:border-stone-900 hover:text-stone-900 dark:border-stone-700 dark:bg-stone-900/50 dark:text-stone-300 dark:hover:border-stone-100 dark:hover:text-stone-100"
  }
  @html.button(
    class=class_name,
    title=editor_tool_label(tool),
    on_click=dispatch(EditorSetTool(tool)),
    @html.span(class="display-font leading-none", editor_tool_symbol(tool)),
  )
}

///|
fn editor_grid_button(
  dispatch : @rabbita.Dispatch[AppMsg],
  msg : AppMsg,
  label : String,
) -> @html.Html {
  @html.button(
    class="border border-stone-300/70 bg-white/60 px-3 py-2 text-xs font-semibold uppercase tracking-[0.16em] text-stone-700 transition hover:border-stone-900 hover:text-stone-900 dark:border-stone-700 dark:bg-stone-900/40 dark:text-stone-200 dark:hover:border-stone-100 dark:hover:text-stone-100",
    on_click=dispatch(msg),
    label,
  )
}

///|
fn editor_builder_symbol(
  editor : EditorModel,
  builder : EditorBuilder,
) -> String {
  match builder {
    AtomBuilder => if editor.atomName == "" { "A" } else { editor.atomName }
    Pi1Builder => "π₁"
    Pi2Builder => "π₂"
    SpaceBuilder => "□"
    AndBuilder => "∧"
    OrBuilder => "∨"
    ImplBuilder => "→"
    NegBuilder => "¬"
  }
}

///|
fn editor_builder_name(builder : EditorBuilder) -> String {
  match builder {
    AtomBuilder => "Atom"
    Pi1Builder => "π₁"
    Pi2Builder => "π₂"
    SpaceBuilder => "Space"
    AndBuilder => "And"
    OrBuilder => "Or"
    ImplBuilder => "Implication"
    NegBuilder => "Negation"
  }
}

///|
fn editor_builder_value(builder : EditorBuilder) -> String {
  match builder {
    AtomBuilder => "atom"
    Pi1Builder => "pi1"
    Pi2Builder => "pi2"
    SpaceBuilder => "space"
    AndBuilder => "and"
    OrBuilder => "or"
    ImplBuilder => "impl"
    NegBuilder => "neg"
  }
}

///|
fn editor_builder_button(
  dispatch : @rabbita.Dispatch[AppMsg],
  editor : EditorModel,
  builder : EditorBuilder,
) -> @html.Html {
  let is_active = editor.builder == builder
  let class_name = if is_active {
    "flex aspect-square items-center justify-center border border-stone-900 bg-stone-900 text-2xl text-white dark:border-stone-100 dark:bg-stone-100 dark:text-stone-900"
  } else {
    "flex aspect-square items-center justify-center border border-stone-300/70 bg-white/70 text-2xl text-stone-700 transition hover:border-stone-900 hover:text-stone-900 dark:border-stone-700 dark:bg-stone-900/50 dark:text-stone-300 dark:hover:border-stone-100 dark:hover:text-stone-100"
  }
  @html.button(
    class=class_name,
    title=editor_builder_name(builder),
    on_click=dispatch(EditorSetBuilder(editor_builder_value(builder))),
    @html.span(
      class="display-font leading-none",
      editor_builder_symbol(editor, builder),
    ),
  )
}

///|
fn editor_piece_role(tool : Tool) -> String {
  match tool {
    Box => "Box"
    Target => "Target"
    _ => "Stored"
  }
}

///|
fn editor_grid_view(
  editor : EditorModel,
  dispatch : @rabbita.Dispatch[AppMsg],
  fit? : BoardFit? = None,
) -> @html.Html {
  let level = editor.level
  let space_id = editor_space_id(editor)
  let space = editor_space(editor)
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
  let cells : Array[@html.Html] = []
  for y in 0..<height {
    for x in 0..<width {
      let pos : Position = { x, y }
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
              SpaceBox(index) => level_space_thumbnail_view(editor.level, index, 1)
              _ => None
            }
            cell_children.push(
              @html.div(
                class=crate_class(b.kind, false),
                compact_entity_view(b.kind, thumbnail~),
              ),
            )
          }
        None => ()
      }
      if is_player {
        cell_children.push(
          @html.div(
            class="player-marker",
            @html.span(class="player-symbol", "λ"),
          ),
        )
      }
      let attrs = @html.Attrs::build().on_click(_ => {
        dispatch(EditorApplyCell(pos))
      })
      let class_name = "cursor-pointer hover:ring-1 hover:ring-stone-500/60 " +
        board_cell_class(target, is_wall)
      cells.push(@html.div(class=class_name, attrs~, cell_children))
    }
  }
  let (shell_class, shell_style) = match fit {
    Some(size) =>
      (
        "mx-auto grid gap-px",
        [
          "width: \{size.width}px;",
          "height: \{size.height}px;",
          "grid-template-columns: repeat(\{width}, minmax(0, 1fr));",
          "grid-template-rows: repeat(\{height}, minmax(0, 1fr));",
        ],
      )
    None =>
      (
        "mx-auto grid w-full max-w-[920px] gap-px",
        [
          "aspect-ratio: \{width} / \{height};",
          "grid-template-columns: repeat(\{width}, minmax(0, 1fr));",
          "grid-template-rows: repeat(\{height}, minmax(0, 1fr));",
        ],
      )
  }
  @html.div(class="game-grid-frame p-4 md:p-6", [
    @html.div(class=shell_class, style=shell_style, cells),
  ])
}

///|
fn editor_sidebar(
  model : AppModel,
  dispatch : @rabbita.Dispatch[AppMsg],
) -> @html.Html {
  let editor = model.editor
  let piece_error = editor_piece_error(editor)
  @html.div(class="w-full space-y-4", [
    @html.div(class="game-sidebar-card p-3", [
      @html.div(class="mb-3 flex items-center justify-between gap-3", [
        @html.p(
          class="hud-label text-[11px] uppercase tracking-[0.2em] text-stone-500",
          "Tool",
        ),
        @html.p(
          class="hud-value text-xs text-stone-500 dark:text-stone-400",
          editor_tool_label(editor.tool),
        ),
      ]),
      @html.div(class="grid grid-cols-5 gap-2", [
        editor_tool_button(dispatch, WallTool, editor.tool),
        editor_tool_button(dispatch, Player, editor.tool),
        editor_tool_button(dispatch, Target, editor.tool),
        editor_tool_button(dispatch, Box, editor.tool),
        editor_tool_button(dispatch, Eraser, editor.tool),
      ]),
    ]),
    @html.div(class="game-sidebar-card p-3", [
      @html.div(class="mb-3 flex items-center justify-between gap-3", [
        @html.p(
          class="hud-label text-[11px] uppercase tracking-[0.2em] text-stone-500",
          "\{editor_piece_role(editor.tool)} Piece",
        ),
        @html.p(
          class="hud-value text-xs text-stone-500 dark:text-stone-400",
          editor_builder_name(editor.builder),
        ),
      ]),
      @html.div(class="mt-3 grid grid-cols-4 gap-2", [
        editor_builder_button(dispatch, editor, AtomBuilder),
        editor_builder_button(dispatch, editor, Pi1Builder),
        editor_builder_button(dispatch, editor, Pi2Builder),
        editor_builder_button(dispatch, editor, SpaceBuilder),
        editor_builder_button(dispatch, editor, AndBuilder),
        editor_builder_button(dispatch, editor, OrBuilder),
        editor_builder_button(dispatch, editor, ImplBuilder),
        editor_builder_button(dispatch, editor, NegBuilder),
      ]),
      if editor.builder == AtomBuilder {
        @html.div(class="mt-3 space-y-1", [
          @html.label(
            class="hud-label text-[11px] uppercase tracking-[0.2em] text-stone-500",
            "Atom",
          ),
          @html.input(
            class="w-full border border-stone-300/70 bg-white/70 px-3 py-2 text-center text-sm font-semibold uppercase text-stone-900 outline-none transition focus:border-stone-900 dark:border-stone-700 dark:bg-stone-900/60 dark:text-stone-100 dark:focus:border-stone-100",
            value=editor.atomName,
            maxlength=2,
            on_input=dispatch.map(value => EditorSetAtomName(value)),
            empty_children,
          ),
        ])
      } else if builder_supports_space_input(editor.builder) {
        @html.div(class="mt-3 space-y-1", [
          @html.label(
            class="hud-label text-[11px] uppercase tracking-[0.2em] text-stone-500",
            "Space Index",
          ),
          @html.input(
            class="w-full border border-stone-300/70 bg-white/70 px-3 py-2 text-center text-sm font-semibold text-stone-900 outline-none transition focus:border-stone-900 dark:border-stone-700 dark:bg-stone-900/60 dark:text-stone-100 dark:focus:border-stone-100",
            value=editor.spaceIndexText,
            on_input=dispatch.map(value => EditorSetSpaceIndex(value)),
            empty_children,
          ),
          match piece_error {
            Some(message) =>
              @html.p(class="text-xs text-rose-700 dark:text-rose-300", message)
            None =>
              @html.p(
                class="text-xs text-stone-500 dark:text-stone-400",
                "Index into level.spaces. Root space is 0.",
              )
          },
        ])
      } else if builder_supports_formula_input(editor.builder) {
        @html.div(class="mt-3 space-y-1", [
          @html.label(
            class="hud-label text-[11px] uppercase tracking-[0.2em] text-stone-500",
            "Formula",
          ),
          @html.input(
            class="w-full border border-stone-300/70 bg-white/70 px-3 py-2 text-sm font-medium text-stone-900 outline-none transition focus:border-stone-900 dark:border-stone-700 dark:bg-stone-900/60 dark:text-stone-100 dark:focus:border-stone-100",
            value=editor.formulaText,
            placeholder=default_formula_text(editor.builder),
            on_input=dispatch.map(value => EditorSetFormulaText(value)),
            empty_children,
          ),
          match piece_error {
            Some(message) =>
              @html.p(class="text-xs text-rose-700 dark:text-rose-300", message)
            None =>
              @html.p(
                class="text-xs text-stone-500 dark:text-stone-400",
                "Syntax: A -> B, A & B, A | B, !A",
              )
          },
        ])
      } else {
        @html.nothing
      },
    ]),
  ])
}

///|
fn backup_overlay(
  model : AppModel,
  dispatch : @rabbita.Dispatch[AppMsg],
) -> @html.Html {
  guard model.showBackups else { return @html.nothing }
  let backups = rev_backup(model.gameModel)
  @html.div(
    class="fixed inset-0 z-40 flex items-center justify-center bg-stone-950/60 px-4",
    [
      @html.div(
        class="w-full max-w-2xl rounded-2xl bg-white p-6 shadow-2xl dark:bg-stone-900",
        [
          @html.div(class="mb-4 flex items-center justify-between", [
            @html.p(
              class="text-lg font-semibold text-stone-900 dark:text-stone-100",
              "Backups",
            ),
            @html.button(
              class="rounded-lg border border-stone-200 px-3 py-2 text-sm dark:border-stone-700",
              on_click=dispatch(CloseBackups),
              "Close",
            ),
          ]),
          if backups.length() == 0 {
            @html.div(
              class="rounded-xl border border-dashed border-stone-300 px-4 py-6 text-sm text-stone-500",
              "No backups available.",
            )
          } else {
            @html.div(
              class="space-y-3",
              backups.map(backup => {
                @html.div(
                  class="rounded-xl border border-stone-200 bg-stone-50 px-4 py-3 dark:border-stone-800 dark:bg-stone-950",
                  [
                    @html.div(class="flex items-center justify-between gap-3", [
                      @html.div(class="space-y-1", [
                        @html.p(
                          class="text-sm font-semibold text-stone-900 dark:text-stone-100",
                          "Backup #\{backup_timestamp(backup)}",
                        ),
                        @html.p(
                          class="text-xs text-stone-500",
                          "Moves: \{backup_move_count(backup)} | Size: \{backup_width(backup)}x\{backup_height(backup)}",
                        ),
                      ]),
                      @html.button(
                        class="rounded-lg bg-stone-900 px-3 py-2 text-sm font-semibold text-white dark:bg-stone-100 dark:text-stone-900",
                        on_click=dispatch(
                          RestoreBackup(backup_timestamp(backup)),
                        ),
                        "Restore",
                      ),
                    ]),
                  ],
                )
              }),
            )
          },
        ],
      ),
    ],
  )
}

///|
fn completion_overlay(
  model : AppModel,
  dispatch : @rabbita.Dispatch[AppMsg],
) -> @html.Html {
  guard model.showLevelComplete else { return @html.nothing }
  let next_level = next_campaign_level(model)
  @html.div(
    class="fixed inset-0 z-50 flex items-center justify-center bg-stone-950/60 px-4",
    [
      @html.div(
        class="w-full max-w-md border border-stone-300 bg-white p-6 shadow-xl dark:border-stone-700 dark:bg-stone-900",
        [
          @html.div(class="space-y-2", [
            @html.p(
              class="hud-label text-[11px] uppercase tracking-[0.22em] text-stone-500",
              "Level Complete",
            ),
            @html.h2(
              class="display-font text-3xl text-stone-900 dark:text-stone-100",
              current_level_name(model),
            ),
            @html.p(
              class="text-sm leading-7 text-stone-600 dark:text-stone-300",
              "Solved in \{model_move_count(model.gameModel)} moves.",
            ),
            match next_level {
              Some(level) =>
                @html.p(
                  class="text-sm leading-7 text-stone-500 dark:text-stone-400",
                  "Next: \{level.id}. \{level.name}",
                )
              None =>
                @html.p(
                  class="text-sm leading-7 text-stone-500 dark:text-stone-400",
                  "This run is complete.",
                )
            },
          ]),
          @html.div(class="mt-6 flex flex-wrap gap-2", [
            match next_level {
              Some(_) =>
                @html.button(
                  class="border border-stone-900 bg-stone-900 px-4 py-3 text-sm font-semibold text-white dark:border-stone-100 dark:bg-stone-100 dark:text-stone-900",
                  on_click=dispatch(AdvanceToNextLevel),
                  "Next Level",
                )
              None =>
                @html.button(
                  class="border border-stone-900 bg-stone-900 px-4 py-3 text-sm font-semibold text-white dark:border-stone-100 dark:bg-stone-100 dark:text-stone-900",
                  on_click=dispatch(OpenMenu),
                  "Back To Menu",
                )
            },
            @html.button(
              class="border border-stone-300/70 bg-white/60 px-4 py-3 text-sm font-semibold text-stone-700 dark:border-stone-700 dark:bg-stone-900/40 dark:text-stone-200",
              on_click=dispatch(CloseLevelComplete),
              "Stay Here",
            ),
          ]),
        ],
      ),
    ],
  )
}

///|
fn help_overlay(
  model : AppModel,
  dispatch : @rabbita.Dispatch[AppMsg],
) -> @html.Html {
  guard model.showHelp else { return @html.nothing }
  @html.div(
    class="fixed inset-0 z-40 flex items-center justify-center bg-stone-950/60 px-4",
    [
      @html.div(
        class="w-full max-w-xl border border-stone-300 bg-white p-6 shadow-xl dark:border-stone-700 dark:bg-stone-900",
        [
          @html.div(class="mb-5 flex items-center justify-between gap-4", [
            @html.div(class="space-y-1", [
              @html.h2(
                class="display-font text-3xl text-stone-900 dark:text-stone-100",
                "How To Play",
              ),
              @html.p(
                class="text-sm text-stone-500 dark:text-stone-400",
                "Build the target formulas by pushing logic pieces around the board.",
              ),
            ]),
            @html.button(
              class="border border-stone-300/70 bg-white/60 px-3 py-2 text-sm font-semibold text-stone-700 dark:border-stone-700 dark:bg-stone-900/40 dark:text-stone-200",
              on_click=dispatch(CloseHelp),
              "Close",
            ),
          ]),
          @html.div(
            class="space-y-4 text-sm leading-7 text-stone-700 dark:text-stone-200",
            [
              @html.p(
                class="font-medium",
                "1. Move λ with WASD or the arrow keys.",
              ),
              @html.p(
                class="font-medium",
                "2. Push boxes together to combine formulas and tokens.",
              ),
              @html.p(
                class="font-medium",
                "3. A with A -> B produces B. Two formulas can always pair into A & B.",
              ),
              @html.p(
                class="font-medium",
                "4. Use π₁ and π₂ to extract the left or right side of a conjunction.",
              ),
              @html.p(
                class="font-medium",
                "5. A can fill ? ∨ B to make A ∨ B, and B can fill A ∨ ? to make A ∨ B.",
              ),
              @html.p(
                class="font-medium",
                "6. If A -> Q and B -> Q meet, they combine into (A ∨ B) -> Q.",
              ),
              @html.p(
                class="font-medium",
                "7. Place the required formula onto each highlighted target to clear the level.",
              ),
            ],
          ),
        ],
      ),
    ],
  )
}
