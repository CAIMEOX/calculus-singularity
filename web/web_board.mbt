///|
let empty_children : Array[@html.Html] = []

///|
priv struct BoardLookup {
  boxesByCell : Array[Int]
  targetsByCell : Array[Int]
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
    Term(Neg(_)) => "¬"
    Token(Pi1) => "π₁"
    Token(Pi2) => "π₂"
  }
}

///|
fn formula_precedence(formula : Formula) -> Int {
  match formula {
    Implication(_, _) => 10
    And(_, _) => 20
    Neg(_) => 30
    _ => 40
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
      maybe_wrap("¬\{formula_text_prec(inner, 31)}", formula, outer_prec)
    And(left, right) =>
      maybe_wrap(
        "\{formula_text_prec(left, 20)} ∧ \{formula_text_prec(right, 20)}",
        formula,
        outer_prec,
      )
    Implication(left, right) =>
      maybe_wrap(
        "\{formula_text_prec(left, 11)} → \{formula_text_prec(right, 10)}",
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
  }
}

///|
fn entity_symbol_class(kind : EntityKind) -> String {
  let size_class = match kind {
    Term(Atom(name)) if name.length() > 1 => "board-kind-symbol--wide"
    Token(Pi1) | Token(Pi2) => "board-kind-symbol--wide"
    _ => "board-kind-symbol--single"
  }
  let tone_class = match kind {
    Wall => "board-kind-symbol--wall"
    Term(Atom(_)) => "board-kind-symbol--atom"
    Term(Implication(_, _)) => "board-kind-symbol--implication"
    Term(And(_, _)) => "board-kind-symbol--and"
    Term(Neg(_)) => "board-kind-symbol--neg"
    Token(Pi1) => "board-kind-symbol--pi1"
    Token(Pi2) => "board-kind-symbol--pi2"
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
    Term(Neg(_)) => "logic-kind-pill--neg"
    Token(Pi1) => "logic-kind-pill--pi1"
    Token(Pi2) => "logic-kind-pill--pi2"
  }
  "logic-kind-pill \{tone_class}"
}

///|
fn crate_class(kind : EntityKind, hovered : Bool) -> String {
  let tone_class = match kind {
    Term(Atom(_)) => "board-crate--atom"
    Term(Implication(_, _)) => "board-crate--implication"
    Term(And(_, _)) => "board-crate--and"
    Term(Neg(_)) => "board-crate--neg"
    Token(Pi1) => "board-crate--pi1"
    Token(Pi2) => "board-crate--pi2"
    Wall => "board-crate--wall"
  }
  if hovered {
    "board-crate \{tone_class} board-crate--hover"
  } else {
    "board-crate \{tone_class}"
  }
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
fn board_hover_popup(piece : BoardRenderPiece, kind : EntityKind) -> @html.Html {
  if piece.hovered {
    @html.div(class="board-hover-popup", [
      @html.div(class="board-hover-popup__chrome", [
        @html.div(class="board-hover-popup__formula", entity_text(kind)),
      ]),
    ])
  } else {
    @html.nothing
  }
}

///|
fn board_entity_view(
  piece : BoardRenderPiece,
  dispatch : @rabbita.Dispatch[AppMsg],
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
            entity_badge(kind, compact=true),
          ),
          board_hover_popup(piece, kind),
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
) -> @html.Html {
  let pieces : Map[String, @html.Html] = {}
  for piece in board_render_pieces(game, hovered_box_id, motion) {
    pieces[piece.id] = board_entity_view(piece, dispatch)
  }
  for ghost in merge_ghosts(motion) {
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
            cell_children.push(@html.div(class="board-wall", empty_children))
          }
        None => ()
      }
      cells.push(@html.div(class=cell_floor_class(target), cell_children))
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
  @html.div(class="game-grid-frame p-4 md:p-6", [
    @html.div(class=shell_class, style=shell_style, [
      @html.div(
        class="grid h-full w-full gap-px",
        style=[
          "grid-template-columns: repeat(\{width}, minmax(0, 1fr));",
          "grid-template-rows: repeat(\{height}, minmax(0, 1fr));",
        ],
        cells,
      ),
      board_entity_layer(game, hovered_box_id, dispatch, motion, width, height),
    ]),
  ])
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
fn editor_tool_button(
  dispatch : @rabbita.Dispatch[AppMsg],
  tool : Tool,
  current : Tool,
  label : String,
  tone : String,
) -> @html.Html {
  let class_name = if tool == current {
    "rounded-xl px-3 py-3 text-xs font-bold uppercase tracking-[0.2em] text-white shadow-sm \{tone}"
  } else {
    "rounded-xl border border-stone-200 bg-white px-3 py-3 text-xs font-semibold uppercase tracking-[0.2em] text-stone-600 transition hover:bg-stone-50 dark:border-stone-700 dark:bg-stone-900 dark:text-stone-300"
  }
  @html.button(class=class_name, on_click=dispatch(EditorSetTool(tool)), label)
}

///|
fn editor_grid_button(
  dispatch : @rabbita.Dispatch[AppMsg],
  msg : AppMsg,
  label : String,
) -> @html.Html {
  @html.button(
    class="rounded-xl border border-stone-200 bg-white px-3 py-2 text-xs font-semibold uppercase tracking-[0.16em] text-stone-700 transition hover:bg-stone-50 dark:border-stone-700 dark:bg-stone-900 dark:text-stone-200",
    on_click=dispatch(msg),
    label,
  )
}

///|
fn editor_grid_view(
  editor : EditorModel,
  dispatch : @rabbita.Dispatch[AppMsg],
) -> @html.Html {
  let level = editor.level
  let width = level.width
  let height = level.height
  let player = level.playerStart
  let boxes = level.boxes
  let targets = level.targets
  let lookup = build_board_lookup(width, height, boxes, targets)
  let cells : Array[@html.Html] = []
  for y in 0..<height {
    for x in 0..<width {
      let pos : Position = { x, y }
      let target = find_target_at(width, targets, lookup, pos)
      let box = find_box_at(width, boxes, lookup, pos)
      let is_player = player == pos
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
        Some(b) => {
          let box_class = if is_wall {
            "board-wall"
          } else {
            crate_class(b.kind, false)
          }
          cell_children.push(
            @html.div(class=box_class, entity_badge(b.kind, compact=true)),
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
      let class_name = "cursor-pointer hover:-translate-y-[1px] hover:ring-2 hover:ring-blue-300 " +
        cell_floor_class(target)
      cells.push(@html.div(class=class_name, attrs~, cell_children))
    }
  }
  @html.div(class="game-grid-frame p-4 md:p-6", [
    @html.div(
      class="mx-auto grid w-full max-w-[920px] gap-px",
      style=[
        "grid-template-columns: repeat(\{width}, minmax(0, 1fr));",
        "grid-template-rows: repeat(\{height}, minmax(0, 1fr));",
        "aspect-ratio: \{width} / \{height};",
      ],
      cells,
    ),
  ])
}

///|
fn editor_sidebar(
  model : AppModel,
  dispatch : @rabbita.Dispatch[AppMsg],
) -> @html.Html {
  let editor = model.editor
  let level = editor.level
  let piece = selected_entity_kind(editor)
  @html.div(class="w-full space-y-6 lg:max-w-sm", [
    @html.div(
      class="rounded-2xl border border-stone-200 bg-white p-4 shadow-sm dark:border-stone-800 dark:bg-stone-900",
      [
        @html.p(
          class="mb-3 text-xs uppercase tracking-[0.28em] text-stone-500",
          "Level Info",
        ),
        @html.div(class="space-y-3", [
          @html.div(class="space-y-1", [
            @html.label(
              class="text-xs font-semibold uppercase tracking-[0.18em] text-stone-500",
              "Name",
            ),
            @html.input(
              class="w-full rounded-xl border border-stone-200 bg-stone-50 px-3 py-2 text-sm text-stone-900 outline-none transition focus:border-blue-400 dark:border-stone-700 dark:bg-stone-800 dark:text-stone-100",
              value=level.name,
              on_input=dispatch.map(value => EditorSetName(value)),
              empty_children,
            ),
          ]),
          @html.div(class="space-y-1", [
            @html.label(
              class="text-xs font-semibold uppercase tracking-[0.18em] text-stone-500",
              "Description",
            ),
            @html.textarea(
              class="h-24 w-full rounded-xl border border-stone-200 bg-stone-50 px-3 py-2 text-sm text-stone-900 outline-none transition focus:border-blue-400 dark:border-stone-700 dark:bg-stone-800 dark:text-stone-100",
              value=level.description,
              on_input=dispatch.map(value => EditorSetDescription(value)),
              empty_children,
            ),
          ]),
        ]),
      ],
    ),
    @html.div(
      class="rounded-2xl border border-stone-200 bg-white p-4 shadow-sm dark:border-stone-800 dark:bg-stone-900",
      [
        @html.p(
          class="mb-3 text-xs uppercase tracking-[0.28em] text-stone-500",
          "Grid & Player",
        ),
        @html.div(class="grid grid-cols-2 gap-3", [
          @html.div(class="space-y-1", [
            @html.label(
              class="text-xs font-semibold uppercase tracking-[0.18em] text-stone-500",
              "Width",
            ),
            @html.input(
              class="w-full rounded-xl border border-stone-200 bg-stone-50 px-3 py-2 text-center text-sm text-stone-900 outline-none transition focus:border-blue-400 dark:border-stone-700 dark:bg-stone-800 dark:text-stone-100",
              value="\{level.width}",
              on_change=dispatch.map(value => EditorResize(X, value)),
              empty_children,
            ),
          ]),
          @html.div(class="space-y-1", [
            @html.label(
              class="text-xs font-semibold uppercase tracking-[0.18em] text-stone-500",
              "Height",
            ),
            @html.input(
              class="w-full rounded-xl border border-stone-200 bg-stone-50 px-3 py-2 text-center text-sm text-stone-900 outline-none transition focus:border-blue-400 dark:border-stone-700 dark:bg-stone-800 dark:text-stone-100",
              value="\{level.height}",
              on_change=dispatch.map(value => EditorResize(Y, value)),
              empty_children,
            ),
          ]),
        ]),
        @html.div(class="mt-4 space-y-2", [
          @html.p(
            class="text-[11px] font-semibold uppercase tracking-[0.2em] text-stone-500",
            "Insert At Player",
          ),
          @html.div(class="grid grid-cols-2 gap-2", [
            editor_grid_button(dispatch, EditorInsert(Y, 0), "Row Above"),
            editor_grid_button(dispatch, EditorInsert(Y, 1), "Row Below"),
            editor_grid_button(dispatch, EditorInsert(X, 0), "Col Left"),
            editor_grid_button(dispatch, EditorInsert(X, 1), "Col Right"),
          ]),
        ]),
        @html.div(class="mt-4 space-y-2", [
          @html.p(
            class="text-[11px] font-semibold uppercase tracking-[0.2em] text-stone-500",
            "Delete At Player",
          ),
          @html.div(class="grid grid-cols-2 gap-2", [
            editor_grid_button(dispatch, EditorDelete(Y), "Delete Row"),
            editor_grid_button(dispatch, EditorDelete(X), "Delete Col"),
          ]),
        ]),
      ],
    ),
    @html.div(
      class="rounded-2xl border border-stone-200 bg-white p-4 shadow-sm dark:border-stone-800 dark:bg-stone-900",
      [
        @html.div(class="mb-3 flex items-center justify-between gap-3", [
          @html.p(
            class="text-xs uppercase tracking-[0.28em] text-stone-500",
            "Tool",
          ),
          @html.span(
            class="text-xs font-semibold text-stone-500",
            editor_tool_label(editor.tool),
          ),
        ]),
        @html.div(class="grid grid-cols-2 gap-2 xl:grid-cols-3", [
          editor_tool_button(
            dispatch,
            WallTool,
            editor.tool,
            "Wall",
            "bg-stone-900",
          ),
          editor_tool_button(
            dispatch,
            Player,
            editor.tool,
            "Player",
            "bg-blue-600",
          ),
          editor_tool_button(
            dispatch,
            Target,
            editor.tool,
            "Target",
            "bg-emerald-600",
          ),
          editor_tool_button(dispatch, Box, editor.tool, "Box", "bg-amber-600"),
          editor_tool_button(
            dispatch,
            Eraser,
            editor.tool,
            "Eraser",
            "bg-rose-600",
          ),
        ]),
      ],
    ),
    @html.div(
      class="rounded-2xl border border-stone-200 bg-white p-4 shadow-sm dark:border-stone-800 dark:bg-stone-900",
      [
        @html.p(
          class="mb-3 text-xs uppercase tracking-[0.28em] text-stone-500",
          "Box Config",
        ),
        @html.select(
          class="w-full rounded-xl border border-stone-200 bg-stone-50 px-3 py-2 text-sm text-stone-900 outline-none transition focus:border-amber-400 dark:border-stone-700 dark:bg-stone-800 dark:text-stone-100",
          on_change=dispatch.map(value => EditorSetBuilder(value)),
          [
            @html.option(
              value="atom",
              selected=editor.builder == AtomBuilder,
              "Atom",
            ),
            @html.option(
              value="pi1",
              selected=editor.builder == Pi1Builder,
              "π₁",
            ),
            @html.option(
              value="pi2",
              selected=editor.builder == Pi2Builder,
              "π₂",
            ),
            @html.option(
              value="and",
              selected=editor.builder == AndBuilder,
              "A ∧ B",
            ),
            @html.option(
              value="impl",
              selected=editor.builder == ImplBuilder,
              "P → Q",
            ),
            @html.option(
              value="neg",
              selected=editor.builder == NegBuilder,
              "¬A",
            ),
          ],
        ),
        if editor.builder == AtomBuilder {
          @html.div(class="mt-3 space-y-1", [
            @html.label(
              class="text-xs font-semibold uppercase tracking-[0.18em] text-stone-500",
              "Atom Name",
            ),
            @html.input(
              class="w-full rounded-xl border border-stone-200 bg-stone-50 px-3 py-2 text-center text-sm font-semibold uppercase text-stone-900 outline-none transition focus:border-amber-400 dark:border-stone-700 dark:bg-stone-800 dark:text-stone-100",
              value=editor.atomName,
              maxlength=2,
              on_input=dispatch.map(value => EditorSetAtomName(value)),
              empty_children,
            ),
          ])
        } else {
          @html.nothing
        },
        @html.div(
          class="mt-4 rounded-2xl border border-stone-200 bg-stone-50 p-4 dark:border-stone-700 dark:bg-stone-800",
          [
            @html.p(
              class="mb-2 text-[11px] font-semibold uppercase tracking-[0.2em] text-stone-500",
              "Selected Piece",
            ),
            entity_badge(piece),
            @html.p(
              class="mt-3 text-xs leading-6 text-stone-500",
              "Targets and boxes use the selected piece. Walls ignore this config.",
            ),
          ],
        ),
      ],
    ),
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
