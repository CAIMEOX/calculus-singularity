///|
fn play_panel_button(
  dispatch : @rabbita.Dispatch[AppMsg],
  msg : AppMsg,
  label : String,
  primary? : Bool = false,
  dense? : Bool = false,
) -> @html.Html {
  let class_name = if primary {
    if dense {
      "border border-stone-900 bg-stone-900 px-3 py-2 text-left text-xs font-semibold text-white dark:border-stone-100 dark:bg-stone-100 dark:text-stone-900"
    } else {
      "border border-stone-900 bg-stone-900 px-4 py-3 text-left text-sm font-semibold text-white dark:border-stone-100 dark:bg-stone-100 dark:text-stone-900"
    }
  } else if dense {
    "border border-stone-300/70 bg-white/60 px-3 py-2 text-left text-xs font-semibold text-stone-700 dark:border-stone-700 dark:bg-stone-900/40 dark:text-stone-200"
  } else {
    "border border-stone-300/70 bg-white/60 px-4 py-3 text-left text-sm font-semibold text-stone-700 dark:border-stone-700 dark:bg-stone-900/40 dark:text-stone-200"
  }
  @html.button(class=class_name, on_click=dispatch(msg), label)
}

///|
fn replay_controls(
  dispatch : @rabbita.Dispatch[AppMsg],
  current_step : Int,
  total_steps : Int,
  is_history_view : Bool,
  is_playing : Bool,
  dense? : Bool = false,
) -> @html.Html {
  let rail_class = if dense {
    "game-replay-rail shrink-0 px-5 py-4"
  } else {
    "game-replay-rail shrink-0 p-6"
  }
  let count_class = if dense {
    "display-font text-3xl text-stone-900 dark:text-stone-100"
  } else {
    "display-font text-4xl text-stone-900 dark:text-stone-100"
  }
  let slider_class = if dense {
    "mb-4 h-6 w-full accent-stone-900 dark:accent-stone-100"
  } else {
    "mb-6 h-8 w-full accent-stone-900 dark:accent-stone-100"
  }
  if total_steps == 0 {
    @html.div(
      class="\{rail_class} text-sm text-stone-500 dark:text-stone-400",
      "No replay history yet.",
    )
  } else {
    @html.div(class=rail_class, [
      @html.div(class="mb-4 flex flex-wrap items-end justify-between gap-4", [
        @html.div(class="flex items-baseline gap-3", [
          @html.span(class=count_class, "\{current_step}"),
          @html.span(
            class="text-sm text-stone-500 dark:text-stone-400",
            "/ \{total_steps}",
          ),
        ]),
        if is_history_view {
          @html.span(
            class="text-xs text-stone-500 dark:text-stone-400",
            "history",
          )
        } else {
          @html.nothing
        },
      ]),
      @html.input(
        input_type=@html.Range,
        class=slider_class,
        min=0,
        max=total_steps,
        value="\{current_step}",
        on_input=dispatch.map(value => ReplaySeek(value)),
        empty_children,
      ),
      @html.div(class="flex flex-wrap gap-2", [
        play_panel_button(dispatch, ReplayToStart, "Start", dense~),
        play_panel_button(dispatch, ReplayStepPrev, "Prev", dense~),
        play_panel_button(
          dispatch,
          ToggleReplay,
          if is_playing {
            "Pause"
          } else {
            "Play"
          },
          primary=true,
          dense~,
        ),
        play_panel_button(dispatch, ReplayStepNext, "Next", dense~),
        play_panel_button(dispatch, ReplayToLive, "Live", dense~),
        if is_history_view {
          @html.button(
            class=if dense {
              "border border-amber-300 bg-amber-50 px-3 py-2 text-left text-xs font-semibold text-amber-900"
            } else {
              "border border-amber-300 bg-amber-50 px-4 py-3 text-left text-sm font-semibold text-amber-900"
            },
            on_click=dispatch(RestoreHistory),
            "Restore Here",
          )
        } else {
          @html.nothing
        },
      ]),
    ])
  }
}

///|
fn play_command_deck(
  dispatch : @rabbita.Dispatch[AppMsg],
  compact? : Bool = false,
) -> @html.Html {
  let shell_class = if compact {
    "game-sidebar-card flex h-full min-w-[316px] max-w-[344px] flex-col p-4"
  } else {
    "game-sidebar-card p-4"
  }
  let grid_class = if compact {
    "grid grid-cols-2 gap-2"
  } else {
    "grid gap-2 sm:grid-cols-2 xl:grid-cols-1"
  }
  @html.section(class=shell_class, [
    @html.div(class=grid_class, [
      play_panel_button(dispatch, CreateBackup, "Backup", dense=compact),
      play_panel_button(dispatch, OpenBackups, "Show Backups", dense=compact),
      play_panel_button(dispatch, UndoMove, "Undo", dense=compact),
      play_panel_button(dispatch, ResetLevelMsg, "Reset", dense=compact),
      play_panel_button(dispatch, ExportReplay, "Export Replay", dense=compact),
      play_panel_button(dispatch, ImportReplay, "Import Replay", dense=compact),
      play_panel_button(
        dispatch,
        OpenEditorFromPlay,
        "Open Level Editor",
        primary=true,
        dense=compact,
      ),
    ]),
  ])
}

///|
fn play_context_card(
  game : GameModel,
  hovered_box_id : String?,
  compact? : Bool = false,
) -> @html.Html {
  let shell_class = if compact {
    "game-sidebar-card flex h-full min-w-[316px] max-w-[344px] flex-col p-4"
  } else {
    "game-sidebar-card flex min-h-0 flex-col p-4"
  }
  @html.section(class=shell_class, [
    @html.div(
      class="min-h-0 flex-1 overflow-auto text-sm text-stone-600 dark:text-stone-300",
      board_sidebar_terms(game, hovered_box_id),
    ),
  ])
}

///|
fn play_objective_card(game : GameModel, compact? : Bool = false) -> @html.Html {
  let shell_class = if compact {
    "game-sidebar-card flex h-full min-w-[316px] max-w-[344px] flex-col p-4"
  } else {
    "game-sidebar-card flex min-h-0 flex-col p-4"
  }
  @html.section(class=shell_class, [
    @html.div(class="min-h-0 flex-1 overflow-auto", board_sidebar_goals(game)),
  ])
}

///|
fn play_stage(
  dispatch : @rabbita.Dispatch[AppMsg],
  model : AppModel,
  play : PlayViewData,
) -> @html.Html {
  let stage_class = if play.layout.shortHeight {
    "game-stage grid min-h-0 flex-1 p-4 xl:p-5"
  } else {
    "game-stage grid min-h-0 flex-1 p-5 xl:p-6"
  }
  let board_padding = if play.layout.shortHeight { "py-1" } else { "py-2" }
  @html.section(
    class=stage_class,
    style=["grid-template-rows: minmax(0, 1fr) auto;"],
    [
      @html.div(
        class="flex min-h-0 items-center justify-center overflow-visible \{board_padding}",
        board_grid_view(
          play.displayModel,
          model.hoveredBoxId,
          dispatch,
          fit=Some(play.layout.boardFit),
          motion=model.boardMotion,
        ),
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
    ],
  )
}

///|
fn play_wide_body(
  dispatch : @rabbita.Dispatch[AppMsg],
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
            play_command_deck(dispatch),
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
  dispatch : @rabbita.Dispatch[AppMsg],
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
            play_command_deck(dispatch, compact=true),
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
fn play_view(
  dispatch : @rabbita.Dispatch[AppMsg],
  model : AppModel,
) -> @html.Html {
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
  @html.div(
    class="\{page_class(model)} h-screen overflow-hidden overscroll-none",
    [
      backup_overlay(model, dispatch),
      @html.main_(
        class="relative mx-auto flex h-full min-h-0 w-full max-w-[1520px] flex-col px-3 py-3 sm:px-4 sm:py-4 lg:px-6 lg:py-5",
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
                  play_panel_button(dispatch, OpenMenu, "Menu"),
                  @html.button(
                    class="border border-stone-300/70 bg-white/60 px-4 py-3 text-sm font-semibold text-stone-700 dark:border-stone-700 dark:bg-stone-900/40 dark:text-stone-200",
                    on_click=dispatch(ToggleDarkMode),
                    if model.darkMode {
                      "Light"
                    } else {
                      "Dark"
                    },
                  ),
                ]),
              ]),
              notice_view(model),
              body,
            ],
          ),
        ],
      ),
    ],
  )
}
