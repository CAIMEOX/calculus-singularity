///|
fn edit_view(dispatch : @rabbita.Emit[AppMsg], model : AppModel) -> @html.Html {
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
                editor_grid_view(
                  model.editor,
                  dispatch,
                  dark=model.darkMode,
                  fit=Some(board_fit),
                ),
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
