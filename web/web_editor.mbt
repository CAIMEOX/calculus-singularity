///|
fn toolbar_icon_button(
  dispatch : @rabbita.Dispatch[AppMsg],
  msg : AppMsg,
  symbol : String,
  label : String,
  primary? : Bool = false,
  muted? : Bool = false,
) -> @html.Html {
  let class_name = if muted {
    "flex h-11 w-11 items-center justify-center border border-stone-200 bg-stone-100/70 text-stone-400 dark:border-stone-800 dark:bg-stone-900/30 dark:text-stone-600"
  } else if primary {
    "flex h-11 w-11 items-center justify-center border border-stone-900 bg-stone-900 text-white dark:border-stone-100 dark:bg-stone-100 dark:text-stone-900"
  } else {
    "flex h-11 w-11 items-center justify-center border border-stone-300/70 bg-white/60 text-stone-700 dark:border-stone-700 dark:bg-stone-900/40 dark:text-stone-200"
  }
  let attrs = @html.Attrs::build().aria_label(label)
  @html.button(
    class=class_name,
    title=label,
    on_click=dispatch(msg),
    attrs~,
    @html.span(class="text-lg leading-none", symbol),
  )
}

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
  dispatch : @rabbita.Dispatch[AppMsg],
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
          empty_children,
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
  dispatch : @rabbita.Dispatch[AppMsg],
  index : Int,
  current : Int,
  player_space : Int,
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
  dispatch : @rabbita.Dispatch[AppMsg],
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
fn opening_text(value : Int?) -> String {
  match value {
    Some(index) => "\{index}"
    None => ""
  }
}

///|
fn opening_input(
  dispatch : @rabbita.Dispatch[AppMsg],
  side : SpaceSide,
  label : String,
  value : Int?,
) -> @html.Html {
  editor_meta_field(
    label,
    @html.input(
      class="w-full border border-stone-300/70 bg-white/70 px-3 py-2 text-center text-sm font-medium text-stone-900 outline-none transition focus:border-stone-900 dark:border-stone-700 dark:bg-stone-900/60 dark:text-stone-100 dark:focus:border-stone-100",
      value=opening_text(value),
      placeholder="closed",
      on_change=dispatch.map(text => EditorSetOpening(side, text)),
      empty_children,
    ),
  )
}

///|
fn editor_board_panel(
  dispatch : @rabbita.Dispatch[AppMsg],
  model : AppModel,
) -> @html.Html {
  let level = model.editor.level
  let space_id = editor_space_id(model.editor)
  let space = editor_space(model.editor)
  let player = level.playerStartLoc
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
    @html.div(class="grid grid-cols-2 gap-3", [
      editor_meta_field(
        "Width",
        @html.input(
          class="w-full border border-stone-300/70 bg-white/70 px-3 py-2 text-center text-sm font-medium text-stone-900 outline-none transition focus:border-stone-900 dark:border-stone-700 dark:bg-stone-900/60 dark:text-stone-100 dark:focus:border-stone-100",
          value="\{space.width}",
          on_change=dispatch.map(value => EditorResize(X, value)),
          empty_children,
        ),
      ),
      editor_meta_field(
        "Height",
        @html.input(
          class="w-full border border-stone-300/70 bg-white/70 px-3 py-2 text-center text-sm font-medium text-stone-900 outline-none transition focus:border-stone-900 dark:border-stone-700 dark:bg-stone-900/60 dark:text-stone-100 dark:focus:border-stone-100",
          value="\{space.height}",
          on_change=dispatch.map(value => EditorResize(Y, value)),
          empty_children,
        ),
      ),
    ]),
    @html.div(class="mt-3 grid grid-cols-2 gap-3", [
      opening_input(dispatch, TopSide, "Top x", space.openings.top),
      opening_input(dispatch, RightSide, "Right y", space.openings.right),
      opening_input(dispatch, BottomSide, "Bottom x", space.openings.bottom),
      opening_input(dispatch, LeftSide, "Left y", space.openings.left),
    ]),
    @html.div(class="mt-3 grid grid-cols-3 gap-2", [
      editor_grid_button(dispatch, EditorInsert(Y, 0), "+R"),
      editor_grid_button(dispatch, EditorInsert(Y, 1), "R+"),
      editor_grid_button(dispatch, EditorDelete(Y), "-R"),
      editor_grid_button(dispatch, EditorInsert(X, 0), "+C"),
      editor_grid_button(dispatch, EditorInsert(X, 1), "C+"),
      editor_grid_button(dispatch, EditorDelete(X), "-C"),
    ]),
  ])
}

///|
fn edit_view(
  dispatch : @rabbita.Dispatch[AppMsg],
  model : AppModel,
) -> @html.Html {
  let can_undo = model.editor.history.length() > 0
  let board_fit = derive_editor_board_fit(model)
  @html.div(class=page_class(model), [
    @html.main_(
      class="mx-auto flex min-h-screen max-w-[1520px] flex-col gap-5 px-4 py-6 md:px-6",
      [
        @html.div(class="flex flex-wrap items-start justify-between gap-4", [
          @html.div(class="space-y-1", [
            @html.p(
              class="hud-label text-[11px] uppercase tracking-[0.3em] text-stone-500",
              "Editor",
            ),
            @html.h1(
              class="display-font text-4xl text-stone-900 dark:text-stone-100",
              model.editor.level.name,
            ),
          ]),
          @html.div(class="flex flex-wrap justify-end gap-2", [
            toolbar_icon_button(dispatch, ReturnFromEditor, "←", "Back"),
            toolbar_icon_button(
              dispatch,
              ToggleDarkMode,
              if model.darkMode {
                "☼"
              } else {
                "☾"
              },
              if model.darkMode {
                "Light Mode"
              } else {
                "Dark Mode"
              },
            ),
            toolbar_icon_button(
              dispatch,
              EditorUndo,
              "↶",
              "Undo",
              muted=!can_undo,
            ),
            toolbar_icon_button(
              dispatch,
              SaveEditorLevel,
              "▣",
              "Save To Library",
            ),
            toolbar_icon_button(
              dispatch,
              ShareEditorLevel,
              "⤴",
              "Copy Share Link",
            ),
            toolbar_icon_button(
              dispatch,
              EditorImportLevel,
              "↓",
              "Import JSON",
            ),
            toolbar_icon_button(
              dispatch,
              EditorExportLevel,
              "↑",
              "Export JSON",
            ),
            toolbar_icon_button(
              dispatch,
              EditorPlayLevel,
              "▶",
              "Test",
              primary=true,
            ),
          ]),
        ]),
        notice_view(model),
        @html.div(
          class="grid min-h-0 flex-1 gap-5 xl:grid-cols-[minmax(0,1fr)_20rem]",
          [
            @html.div(class="flex min-h-0 flex-col", [
              @html.section(
                class="game-stage flex min-h-0 flex-1 items-center justify-center p-4 md:p-6",
                editor_grid_view(model.editor, dispatch, fit=Some(board_fit)),
              ),
            ]),
            @html.aside(class="min-h-0 overflow-hidden", [
              @html.div(class="flex h-full min-h-0 flex-col gap-4", [
                @html.div(class="min-h-0 flex-1 overflow-auto pr-1", [
                  @html.div(class="space-y-4", [
                    editor_spaces_panel(dispatch, model),
                    editor_sidebar(model, dispatch),
                    editor_meta_panel(dispatch, model),
                    editor_board_panel(dispatch, model),
                  ]),
                ]),
              ]),
            ]),
          ],
        ),
      ],
    ),
  ])
}
