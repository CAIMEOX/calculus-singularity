///|
fn editor_action_button(
  dispatch : @rabbita.Dispatch[AppMsg],
  msg : AppMsg,
  label : String,
  emphasis? : Bool = false,
) -> @html.Html {
  let class_name = if emphasis {
    "rounded-xl bg-stone-900 px-4 py-2 text-sm font-semibold text-white dark:bg-stone-100 dark:text-stone-900"
  } else {
    "rounded-xl border border-stone-300 px-4 py-2 text-sm font-semibold dark:border-stone-700"
  }
  @html.button(class=class_name, on_click=dispatch(msg), label)
}

///|
fn edit_view(
  dispatch : @rabbita.Dispatch[AppMsg],
  model : AppModel,
) -> @html.Html {
  let player = model.editor.level.playerStart
  let can_undo = model.editor.history.length() > 0
  let undo_class = if can_undo {
    "rounded-xl border border-stone-300 px-4 py-2 text-sm font-semibold dark:border-stone-700"
  } else {
    "rounded-xl border border-stone-200 px-4 py-2 text-sm font-semibold text-stone-400 dark:border-stone-800"
  }
  @html.div(class=page_class(model), [
    @html.main_(
      class="mx-auto flex min-h-screen max-w-7xl flex-col gap-6 px-4 py-6",
      [
        @html.div(class="flex flex-wrap items-start justify-between gap-4", [
          @html.div(class="space-y-1", [
            @html.p(
              class="text-xs uppercase tracking-[0.28em] text-stone-500",
              "Level Editor",
            ),
            @html.h1(
              class="display-font text-4xl text-stone-900 dark:text-stone-100",
              model.editor.level.name,
            ),
            @html.p(
              class="max-w-2xl text-sm leading-7 text-stone-500",
              "Edit the board directly on the grid. JSON import/export and test-play now run in MoonBit through Rabbita commands.",
            ),
          ]),
          @html.div(class="flex flex-wrap gap-2", [
            editor_action_button(dispatch, ReturnFromEditor, "Back"),
            editor_action_button(
              dispatch,
              ToggleDarkMode,
              if model.darkMode {
                "Light"
              } else {
                "Dark"
              },
            ),
          ]),
        ]),
        notice_view(model),
        @html.div(class="flex flex-wrap gap-2", [
          @html.button(class=undo_class, on_click=dispatch(EditorUndo), "Undo"),
          editor_action_button(dispatch, SaveEditorLevel, "Save To Library"),
          editor_action_button(dispatch, EditorImportLevel, "Import JSON"),
          editor_action_button(dispatch, EditorExportLevel, "Export JSON"),
          editor_action_button(
            dispatch,
            EditorPlayLevel,
            "Test Level",
            emphasis=true,
          ),
        ]),
        @html.div(class="flex flex-1 flex-col gap-6 lg:flex-row", [
          @html.div(class="flex-1 space-y-4", [
            editor_grid_view(model.editor, dispatch),
            @html.div(
              class="rounded-2xl border border-stone-200 bg-white px-4 py-3 text-sm text-stone-600 shadow-sm dark:border-stone-800 dark:bg-stone-900 dark:text-stone-300",
              [
                @html.span(
                  class="font-semibold text-stone-900 dark:text-stone-100",
                  "Player",
                ),
                @html.span(class="mx-2 text-stone-400", "|"),
                @html.span("x = \{player.x}, y = \{player.y}"),
                @html.span(class="mx-2 text-stone-400", "|"),
                @html.span("Tool: \{editor_tool_label(model.editor.tool)}"),
              ],
            ),
          ]),
          editor_sidebar(model, dispatch),
        ]),
      ],
    ),
  ])
}
