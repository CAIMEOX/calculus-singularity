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
