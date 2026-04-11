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
