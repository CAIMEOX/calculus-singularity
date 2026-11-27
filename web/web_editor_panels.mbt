///|
fn editor_meta_field(label : String, control : @html.Html) -> @html.Html {
  @html.div(class="space-y-2", [
    @html.p(
      class="hud-label text-[11px] uppercase tracking-[0.2em] text-stone-500",
      label,
    ),
    control,
  ])
}

///|
fn editor_meta_panel(
  dispatch : @rabbita.Emit[AppMsg],
  model : AppModel,
) -> @html.Html {
  let level = model.editor.level
  @html.section(class="game-sidebar-card p-3", [
    @html.p(
      class="mb-3 hud-label text-[11px] uppercase tracking-[0.2em] text-stone-500",
      "Level",
    ),
    @html.div(class="space-y-3", [
      editor_meta_field(
        "Name",
        @html.input(
          class="w-full border border-stone-300/70 bg-white/70 px-3 py-2 text-sm font-medium text-stone-900 outline-none transition focus:border-stone-900 dark:border-stone-700 dark:bg-stone-900/60 dark:text-stone-100 dark:focus:border-stone-100",
          value=level.name,
          on_input=dispatch.map(value => EditorSetName(value)),
        ),
      ),
      editor_meta_field(
        "Desc",
        @html.textarea(
          class="h-20 w-full border border-stone-300/70 bg-white/70 px-3 py-2 text-sm text-stone-900 outline-none transition focus:border-stone-900 dark:border-stone-700 dark:bg-stone-900/60 dark:text-stone-100 dark:focus:border-stone-100",
          value=level.description,
          on_input=dispatch.map(value => EditorSetDescription(value)),
          empty_children,
        ),
      ),
    ]),
  ])
}

///|
fn editor_space_button(
  dispatch : @rabbita.Emit[AppMsg],
  index : Int32,
  current : Int32,
  player_space : Int32,
) -> @html.Html {
  let class_name = if index == current {
    "flex items-center justify-between gap-2 border border-stone-900 bg-stone-900 px-3 py-2 text-sm font-semibold text-white dark:border-stone-100 dark:bg-stone-100 dark:text-stone-900"
  } else {
    "flex items-center justify-between gap-2 border border-stone-300/70 bg-white/70 px-3 py-2 text-sm font-semibold text-stone-700 dark:border-stone-700 dark:bg-stone-900/50 dark:text-stone-200"
  }
  @html.button(class=class_name, on_click=dispatch(EditorSelectSpace(index)), [
    @html.span("Space \{index}"),
    if index == 0 {
      @html.span(
        class="text-[10px] uppercase tracking-[0.18em] opacity-70",
        "Root",
      )
    } else if player_space == index {
      @html.span(
        class="text-[10px] uppercase tracking-[0.18em] opacity-70",
        "λ",
      )
    } else {
      @html.nothing
    },
  ])
}

///|
fn editor_spaces_panel(
  dispatch : @rabbita.Emit[AppMsg],
  model : AppModel,
) -> @html.Html {
  let current = editor_space_id(model.editor)
  let player_space = model.editor.level.playerStartLoc.space
  let buttons : Array[@html.Html] = []
  for index in 0..<Level::space_count(model.editor.level) {
    buttons.push(editor_space_button(dispatch, index, current, player_space))
  }
  @html.section(class="game-sidebar-card p-3", [
    @html.div(class="mb-3 flex items-center justify-between gap-3", [
      @html.p(
        class="hud-label text-[11px] uppercase tracking-[0.2em] text-stone-500",
        "Spaces",
      ),
      @html.button(
        class="border border-stone-300/70 bg-white/70 px-2 py-1 text-xs font-semibold uppercase tracking-[0.16em] text-stone-700 dark:border-stone-700 dark:bg-stone-900/50 dark:text-stone-200",
        on_click=dispatch(EditorAddSpace),
        "+",
      ),
    ]),
    @html.div(class="space-y-2", buttons),
  ])
}

///|
fn opening_input(
  dispatch : @rabbita.Emit[AppMsg],
  side : SpaceSide,
  label : String,
  value : SpaceOpening?,
) -> @html.Html {
  editor_meta_field(
    label,
    @html.div(class="space-y-2", [
      @html.input(
        class="w-full border border-stone-300/70 bg-white/70 px-3 py-2 text-center text-sm font-medium text-stone-900 outline-none transition focus:border-stone-900 dark:border-stone-700 dark:bg-stone-900/60 dark:text-stone-100 dark:focus:border-stone-100",
        value=opening_offset_text(value),
        placeholder="closed",
        on_change=dispatch.map(text => EditorSetOpeningOffset(side, text)),
      ),
      @html.input(
        class="w-full border border-stone-300/70 bg-white/70 px-3 py-2 text-center text-xs font-medium text-stone-700 outline-none transition focus:border-stone-900 dark:border-stone-700 dark:bg-stone-900/60 dark:text-stone-200 dark:focus:border-stone-100",
        value=opening_portal_text(value),
        placeholder="portal id",
        on_change=dispatch.map(text => EditorSetOpeningPortal(side, text)),
      ),
    ]),
  )
}

///|
fn editor_size_field(
  dispatch : @rabbita.Emit[AppMsg],
  label : String,
  axis : Dim,
  size : Int32,
) -> @html.Html {
  editor_meta_field(
    label,
    @html.input(
      class="w-full border border-stone-300/70 bg-white/70 px-3 py-2 text-center text-sm font-medium text-stone-900 outline-none transition focus:border-stone-900 dark:border-stone-700 dark:bg-stone-900/60 dark:text-stone-100 dark:focus:border-stone-100",
      value="\{size}",
      attrs=@html.Attrs::build().aria_label(label),
      on_change=dispatch.map(value => EditorResize(axis, value)),
    ),
  )
}

///|
fn editor_board_panel(
  dispatch : @rabbita.Emit[AppMsg],
  model : AppModel,
) -> @html.Html {
  let level = model.editor.level
  let space_id = editor_space_id(model.editor)
  let space = editor_space(model.editor)
  let player = level.playerStartLoc
  let square = level.space_is_box(space_id)
  @html.section(class="game-sidebar-card p-3", [
    @html.div(class="mb-3 flex items-center justify-between gap-3", [
      @html.p(
        class="hud-label text-[11px] uppercase tracking-[0.2em] text-stone-500",
        "Space",
      ),
      @html.p(
        class="hud-value text-xs text-stone-500 dark:text-stone-400",
        if player.space == space_id {
          "λ (\{player.pos.x}, \{player.pos.y})"
        } else {
          "Space \{space_id}"
        },
      ),
    ]),
    if square {
      editor_size_field(dispatch, "Side length", X, space.width)
    } else {
      @html.div(class="grid grid-cols-2 gap-3", [
        editor_size_field(dispatch, "Width", X, space.width),
        editor_size_field(dispatch, "Height", Y, space.height),
      ])
    },
    @html.div(class="mt-3 grid grid-cols-2 gap-3", [
      opening_input(dispatch, TopSide, "Top x", space.openings.top),
      opening_input(dispatch, RightSide, "Right y", space.openings.right),
      opening_input(dispatch, BottomSide, "Bottom x", space.openings.bottom),
      opening_input(dispatch, LeftSide, "Left y", space.openings.left),
    ]),
    @html.div(
      class="mt-3 grid grid-cols-3 gap-2",
      if square {
        [
          editor_grid_button(dispatch, EditorInsert(X, 0), "+ Row & Col"),
          editor_grid_button(dispatch, EditorInsert(X, 1), "Row & Col +"),
          editor_grid_button(dispatch, EditorDelete(X), "− Row & Col"),
        ]
      } else {
        [
          editor_grid_button(dispatch, EditorInsert(Y, 0), "+R"),
          editor_grid_button(dispatch, EditorInsert(Y, 1), "R+"),
          editor_grid_button(dispatch, EditorDelete(Y), "-R"),
          editor_grid_button(dispatch, EditorInsert(X, 0), "+C"),
          editor_grid_button(dispatch, EditorInsert(X, 1), "C+"),
          editor_grid_button(dispatch, EditorDelete(X), "-C"),
        ]
      },
    ),
  ])
}
