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
fn editor_board_panel(
  dispatch : @rabbita.Dispatch[AppMsg],
  model : AppModel,
) -> @html.Html {
  let level = model.editor.level
  let player = level.playerStart
  @html.section(class="game-sidebar-card p-3", [
    @html.div(class="mb-3 flex items-center justify-between gap-3", [
      @html.p(
        class="hud-label text-[11px] uppercase tracking-[0.2em] text-stone-500",
        "Board",
      ),
      @html.p(
        class="hud-value text-xs text-stone-500 dark:text-stone-400",
        "λ (\{player.x}, \{player.y})",
      ),
    ]),
    @html.div(class="grid grid-cols-2 gap-3", [
      editor_meta_field(
        "Width",
        @html.input(
          class="w-full border border-stone-300/70 bg-white/70 px-3 py-2 text-center text-sm font-medium text-stone-900 outline-none transition focus:border-stone-900 dark:border-stone-700 dark:bg-stone-900/60 dark:text-stone-100 dark:focus:border-stone-100",
          value="\{level.width}",
          on_change=dispatch.map(value => EditorResize(X, value)),
          empty_children,
        ),
      ),
      editor_meta_field(
        "Height",
        @html.input(
          class="w-full border border-stone-300/70 bg-white/70 px-3 py-2 text-center text-sm font-medium text-stone-900 outline-none transition focus:border-stone-900 dark:border-stone-700 dark:bg-stone-900/60 dark:text-stone-100 dark:focus:border-stone-100",
          value="\{level.height}",
          on_change=dispatch.map(value => EditorResize(Y, value)),
          empty_children,
        ),
      ),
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
