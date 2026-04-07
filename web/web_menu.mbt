///|
fn menu_card(
  level : Level,
  model : AppModel,
  dispatch : @rabbita.Dispatch[AppMsg],
) -> @html.Html {
  let solved = model.solvedLevels.contains(level.id)
  let solved_badge = if solved {
    @html.span(
      class="rounded-full bg-emerald-100 px-3 py-1 text-xs font-bold uppercase tracking-[0.18em] text-emerald-800",
      "Solved",
    )
  } else {
    @html.nothing
  }
  @html.button(
    class="group rounded-2xl border border-stone-200 bg-white p-5 text-left shadow-sm transition hover:-translate-y-1 hover:border-stone-400 hover:shadow-lg dark:border-stone-800 dark:bg-stone-900",
    on_click=dispatch(SelectLevel(level.id)),
    [
      @html.div(class="mb-4 flex items-start justify-between gap-3", [
        @html.div(class="space-y-1", [
          @html.span(
            class="inline-flex rounded-full bg-stone-100 px-3 py-1 text-xs font-bold uppercase tracking-[0.2em] text-stone-700 dark:bg-stone-800 dark:text-stone-200",
            "\{level.id}",
          ),
          @html.h2(
            class="display-font text-3xl text-stone-900 dark:text-stone-100",
            level.name,
          ),
        ]),
        solved_badge,
      ]),
      @html.p(
        class="text-sm leading-6 text-stone-600 dark:text-stone-300",
        level.description,
      ),
    ],
  )
}

///|
fn custom_level_card(
  level : Level,
  dispatch : @rabbita.Dispatch[AppMsg],
) -> @html.Html {
  @html.div(
    class="rounded-2xl border border-stone-200 bg-white p-5 shadow-sm dark:border-stone-800 dark:bg-stone-900",
    [
      @html.div(class="mb-3 flex items-start justify-between gap-3", [
        @html.div(class="space-y-1", [
          @html.span(
            class="inline-flex rounded-full bg-stone-100 px-3 py-1 text-xs font-bold uppercase tracking-[0.2em] text-stone-700 dark:bg-stone-800 dark:text-stone-200",
            "custom",
          ),
          @html.h2(
            class="display-font text-3xl text-stone-900 dark:text-stone-100",
            level.name,
          ),
        ]),
        @html.span(
          class="text-xs uppercase tracking-[0.18em] text-stone-500",
          "\{level.width}x\{level.height}",
        ),
      ]),
      @html.p(
        class="mb-4 text-sm leading-6 text-stone-600 dark:text-stone-300",
        level.description,
      ),
      @html.div(class="flex flex-wrap gap-2", [
        @html.button(
          class="rounded-lg bg-stone-900 px-3 py-2 text-sm font-semibold text-white dark:bg-stone-100 dark:text-stone-900",
          on_click=dispatch(PlayCustomLevel(level.id)),
          "Play",
        ),
        @html.button(
          class="rounded-lg border border-stone-200 px-3 py-2 text-sm dark:border-stone-700",
          on_click=dispatch(EditCustomLevel(level.id)),
          "Edit",
        ),
        @html.button(
          class="rounded-lg border border-rose-200 bg-rose-50 px-3 py-2 text-sm font-semibold text-rose-700",
          on_click=dispatch(DeleteCustomLevel(level.id)),
          "Delete",
        ),
      ]),
    ],
  )
}

///|
fn menu_view(
  dispatch : @rabbita.Dispatch[AppMsg],
  model : AppModel,
) -> @html.Html {
  let levels = get_levels()
  @html.div(class=page_class(model), [
    @html.main_(
      class="mx-auto flex min-h-screen max-w-6xl flex-col gap-10 px-6 py-12",
      [
        @html.div(class="flex items-start justify-between gap-4", [
          @html.div(class="space-y-3", [
            @html.h1(
              class="display-font text-6xl tracking-tight md:text-7xl",
              "Singularity",
            ),
            @html.p(
              class="max-w-2xl text-lg leading-8 text-stone-600 dark:text-stone-300",
              "A sokoban puzzle game with logic",
            ),
          ]),
          @html.button(
            class="rounded-xl border border-stone-300 px-4 py-2 text-sm font-semibold dark:border-stone-700",
            on_click=dispatch(ToggleDarkMode),
            if model.darkMode {
              "Light"
            } else {
              "Dark"
            },
          ),
        ]),
        notice_view(model),
        @html.div(class="flex items-center justify-between", [
          @html.p(
            class="text-sm uppercase tracking-[0.3em] text-stone-500",
            "Campaign",
          ),
          @html.p(
            class="text-sm text-stone-500",
            "\{solved_count(model.solvedLevels)} / \{levels.length()} solved",
          ),
        ]),
        @html.div(
          class="grid gap-4 md:grid-cols-2 xl:grid-cols-3",
          levels.map(level => menu_card(level, model, dispatch)),
        ),
        @html.section(class="space-y-4", [
          @html.div(class="flex items-center justify-between", [
            @html.p(
              class="text-sm uppercase tracking-[0.3em] text-stone-500",
              "Custom Levels",
            ),
            @html.p(
              class="text-sm text-stone-500",
              "\{model.customLevels.length()} saved",
            ),
          ]),
          if model.customLevels.length() == 0 {
            @html.div(
              class="rounded-2xl border border-dashed border-stone-300 bg-white/70 px-4 py-6 text-sm text-stone-500 dark:border-stone-700 dark:bg-stone-900/70",
              "No custom levels saved yet. Use the editor and save a level into the local library.",
            )
          } else {
            @html.div(
              class="grid gap-4 md:grid-cols-2 xl:grid-cols-3",
              model.customLevels.map(level => custom_level_card(level, dispatch)),
            )
          },
        ]),
        @html.section(
          class="rounded-3xl border border-dashed border-stone-300 bg-white/70 p-6 dark:border-stone-700 dark:bg-stone-900/70",
          [
            @html.h2(class="display-font mb-2 text-3xl", "Editor"),
            @html.div(class="flex flex-wrap gap-3", [
              @html.button(
                class="rounded-xl bg-stone-900 px-4 py-2 text-sm font-semibold text-white dark:bg-stone-100 dark:text-stone-900",
                on_click=dispatch(OpenEditor),
                "Open Level Editor",
              ),
              @html.p(
                class="text-sm text-stone-500",
                "Current draft: \{model.editor.level.name}",
              ),
            ]),
          ],
        ),
      ],
    ),
  ])
}
