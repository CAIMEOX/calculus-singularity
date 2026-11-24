///|
fn play_stage(
  dispatch : @rabbita.Emit[AppMsg],
  model : AppModel,
  play : PlayViewData,
) -> @html.Html {
  let stage_class = if play.layout.shortHeight {
    "game-stage grid min-h-0 flex-1 p-4 xl:p-5"
  } else {
    "game-stage grid min-h-0 flex-1 p-5 xl:p-6"
  }
  let board_padding = if play.layout.shortHeight { "py-1" } else { "py-2" }
  let styles = ["grid-template-rows: minmax(0, 1fr) auto;"]
  if play.layout.mode == Compact {
    styles.push("min-height: 26rem;")
  }
  @html.section(class=stage_class, style=styles, [
    @html.div(
      class="flex min-h-0 items-center justify-center overflow-visible \{board_padding}",
      play_board_scene_view(dispatch, model, play),
    ),
    @html.div(
      class="shrink-0",
      style=["min-height: \{play.layout.replayHeight}px;"],
      replay_controls(
        dispatch,
        play.currentStep,
        play.totalSteps,
        play.isHistoryView,
        model.isPlaying,
        dense=play.layout.shortHeight || play.layout.mode == Compact,
      ),
    ),
  ])
}

///|
fn play_wide_body(
  dispatch : @rabbita.Emit[AppMsg],
  model : AppModel,
  play : PlayViewData,
) -> @html.Html {
  @html.div(
    class="mt-5 grid min-h-0 flex-1 gap-5",
    style=["grid-template-columns: minmax(0, 1fr) \{play.layout.hudWidth}px;"],
    [
      @html.div(class="flex min-h-0", [play_stage(dispatch, model, play)]),
      @html.aside(class="min-h-0 overflow-hidden", [
        @html.div(
          class="flex h-full min-h-0 flex-col gap-4 overflow-auto pr-1",
          [
            play_context_card(play.displayModel, model.hoveredBoxId),
            play_objective_card(model.gameModel),
          ],
        ),
      ]),
    ],
  )
}

///|
fn play_compact_body(
  dispatch : @rabbita.Emit[AppMsg],
  model : AppModel,
  play : PlayViewData,
) -> @html.Html {
  @html.div(class="mt-4 flex min-h-0 flex-1 flex-col gap-4", [
    play_stage(dispatch, model, play),
    @html.section(
      class="min-h-0",
      style=["height: \{play.layout.compactHudHeight}px;"],
      [
        @html.div(class="h-full overflow-x-auto overflow-y-hidden pb-2", [
          @html.div(class="flex h-full gap-3 pr-3", [
            play_context_card(
              play.displayModel,
              model.hoveredBoxId,
              compact=true,
            ),
            play_objective_card(model.gameModel, compact=true),
          ]),
        ]),
      ],
    ),
  ])
}

///|
fn play_view(dispatch : @rabbita.Emit[AppMsg], model : AppModel) -> @html.Html {
  let play = derive_play_view(model)
  let is_wide = play.layout.mode == Wide
  let header_class = if is_wide {
    "flex flex-wrap items-start justify-between gap-4"
  } else {
    "flex flex-col gap-4 lg:flex-row lg:items-start lg:justify-between"
  }
  let title_class = if is_wide {
    if play.layout.shortHeight {
      "display-font text-4xl leading-none text-stone-900 dark:text-stone-100 xl:text-5xl"
    } else {
      "display-font text-4xl leading-none text-stone-900 dark:text-stone-100 sm:text-5xl xl:text-6xl"
    }
  } else {
    "display-font text-3xl leading-none text-stone-900 dark:text-stone-100 sm:text-4xl"
  }
  let body = if is_wide {
    play_wide_body(dispatch, model, play)
  } else {
    play_compact_body(dispatch, model, play)
  }
  let page_height = if is_wide {
    "h-screen overflow-hidden overscroll-none"
  } else {
    "min-h-screen"
  }
  let panel_height = if is_wide { "h-full" } else { "min-h-screen" }
  @html.div(class="\{page_class(model)} \{page_height}", [
    completion_overlay(model, dispatch),
    help_overlay(model, dispatch),
    backup_overlay(model, dispatch),
    @html.main_(
      class="relative mx-auto flex \{panel_height} min-h-0 w-full max-w-[1520px] flex-col px-3 py-3 sm:px-4 sm:py-4 lg:px-6 lg:py-5",
      [
        @html.section(
          class="game-panel flex min-h-0 flex-1 flex-col p-4 sm:p-5 xl:p-6",
          [
            @html.div(class=header_class, [
              @html.div(class="max-w-3xl space-y-3", [
                @html.h1(class=title_class, current_level_name(model)),
                @html.p(
                  class="max-w-2xl text-sm leading-7 text-stone-600 dark:text-stone-300",
                  current_level_description(model),
                ),
              ]),
              @html.div(class="flex flex-wrap gap-2 self-start", [
                toolbar_icon_button(dispatch, OpenMenu, "≡", "Menu"),
                toolbar_icon_button(dispatch, OpenHelp, "?", "How To Play"),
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
                toolbar_icon_button(dispatch, CreateBackup, "▣", "Backup"),
                toolbar_icon_button(
                  dispatch,
                  OpenBackups,
                  "▤",
                  "Show Backups",
                ),
                toolbar_icon_button(dispatch, UndoMove, "↶", "Undo"),
                toolbar_icon_button(dispatch, ResetLevelMsg, "⟲", "Reset"),
                toolbar_icon_button(
                  dispatch,
                  ExportReplay,
                  "↑",
                  "Export Replay",
                ),
                toolbar_icon_button(
                  dispatch,
                  ImportReplay,
                  "↓",
                  "Import Replay",
                ),
                toolbar_icon_button(
                  dispatch,
                  OpenEditorFromPlay,
                  "✎",
                  "Open Level Editor",
                  primary=true,
                ),
              ]),
            ]),
            notice_view(model),
            body,
          ],
        ),
      ],
    ),
  ])
}
