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

///|
fn transition_ease(progress : Double) -> Double {
  1.0 - (1.0 - progress) * (1.0 - progress)
}

///|
fn transition_host_geometry(
  board : GameModel,
  board_fit : BoardFit,
  overlay_fit : BoardFit,
  host_pos : Position,
) -> (Double, Double, Double) {
  let cell_width = board_fit.width.to_double() / model_width(board).to_double()
  let cell_height = board_fit.height.to_double() /
    model_height(board).to_double()
  let center_x = (host_pos.x.to_double() + 0.5) * cell_width -
    board_fit.width.to_double() / 2.0
  let center_y = (host_pos.y.to_double() + 0.5) * cell_height -
    board_fit.height.to_double() / 2.0
  let scale = (cell_width / overlay_fit.width.to_double()).min(
    cell_height / overlay_fit.height.to_double(),
  )
  (center_x, center_y, scale)
}

///|
fn transition_focus_scale(host_scale : Double) -> Double {
  (1.0 / host_scale).min(MAX_SPACE_CAMERA_SCALE)
}

///|
fn transition_camera_scale(
  mode : SpaceTransitionMode,
  host_scale : Double,
  ease : Double,
) -> Double {
  let focus = transition_focus_scale(host_scale)
  match mode {
    Entering => 1.0 + (focus - 1.0) * ease
    Exiting => focus + (1.0 - focus) * ease
  }
}

///|
fn transition_camera_weight(
  mode : SpaceTransitionMode,
  ease : Double,
) -> Double {
  match mode {
    Entering => ease
    Exiting => 1.0 - ease
  }
}

///|
fn transition_transform(
  translate_x : Double,
  translate_y : Double,
  scale : Double,
) -> String {
  "translate(\{translate_x}px, \{translate_y}px) scale(\{scale})"
}

///|
fn camera_transform(
  host_x : Double,
  host_y : Double,
  scene_scale : Double,
  weight : Double,
) -> String {
  transition_transform(
    -host_x * scene_scale * weight,
    -host_y * scene_scale * weight,
    scene_scale,
  )
}

///|
fn transition_board_view(
  dispatch : @rabbita.Dispatch[AppMsg],
  game : GameModel,
  fit : BoardFit,
  opacity? : Double = 1.0,
  transform? : String? = None,
  motion? : BoardMotion? = None,
  frameless? : Bool = false,
  show_player? : Bool = true,
) -> @html.Html {
  let styles = ["opacity: \{opacity};"]
  match transform {
    Some(value) => styles.push("transform: \{value};")
    None => ()
  }
  @html.div(
    class="absolute inset-0 flex items-center justify-center pointer-events-none",
    [
      @html.div(
        class="space-transition-layer",
        style=styles,
        board_grid_view(
          game,
          None,
          dispatch,
          fit=Some(fit),
          motion~,
          frameless~,
          show_player~,
        ),
      ),
    ],
  )
}

///|
fn find_host_box_position(game : GameModel, child_space : Int) -> Position? {
  match
    model_boxes(game).search_by(box => {
      match box.kind {
        SpaceBox(index) => index == child_space
        _ => false
      }
    }) {
    Some(index) => Some(model_boxes(game)[index].position)
    None => None
  }
}

///|
fn nested_scene_view(
  dispatch : @rabbita.Dispatch[AppMsg],
  parent_board : GameModel,
  child_board : GameModel,
  layout : PlayLayout,
  host_pos : Position,
  scene_scale : Double,
  scene_weight : Double,
  parent_opacity? : Double = 1.0,
  child_opacity? : Double = 1.0,
  child_motion? : BoardMotion? = None,
) -> @html.Html {
  let parent_fit = board_fit_for_layout(layout, parent_board)
  let child_fit = board_fit_for_layout(layout, child_board)
  let (host_x, host_y, host_scale) = transition_host_geometry(
    parent_board, parent_fit, child_fit, host_pos,
  )
  @html.div(
    class="relative flex h-full min-h-0 w-full items-center justify-center overflow-hidden",
    [
      @html.div(
        class="absolute inset-0",
        style=[
          "transform: \{camera_transform(host_x, host_y, scene_scale, scene_weight)};",
        ],
        [
          transition_board_view(
            dispatch,
            parent_board,
            parent_fit,
            opacity=parent_opacity,
            show_player=false,
          ),
          transition_board_view(
            dispatch,
            child_board,
            child_fit,
            opacity=child_opacity,
            transform=Some(transition_transform(host_x, host_y, host_scale)),
            motion=child_motion,
            frameless=true,
          ),
        ],
      ),
    ],
  )
}

///|
fn steady_nested_board_view(
  dispatch : @rabbita.Dispatch[AppMsg],
  model : AppModel,
  play : PlayViewData,
  parent_board : GameModel,
  host_pos : Position,
) -> @html.Html {
  let child_fit = play.layout.boardFit
  let parent_fit = board_fit_for_layout(play.layout, parent_board)
  let (_, _, host_scale) = transition_host_geometry(
    parent_board, parent_fit, child_fit, host_pos,
  )
  nested_scene_view(
    dispatch,
    parent_board,
    play.displayModel,
    play.layout,
    host_pos,
    transition_focus_scale(host_scale),
    1.0,
    child_motion=model.boardMotion,
  )
}

///|
fn flat_board_view(
  dispatch : @rabbita.Dispatch[AppMsg],
  model : AppModel,
  play : PlayViewData,
) -> @html.Html {
  board_grid_view(
    play.displayModel,
    model.hoveredBoxId,
    dispatch,
    fit=Some(play.layout.boardFit),
    motion=model.boardMotion,
  )
}

///|
fn nested_parent_board_view(
  dispatch : @rabbita.Dispatch[AppMsg],
  model : AppModel,
  play : PlayViewData,
) -> @html.Html {
  match
    model_parent_space(play.displayModel, model_player_space(play.displayModel)) {
    Some(parent_space) =>
      match model_space_view(play.displayModel, parent_space) {
        Some(parent_board) =>
          match
            find_host_box_position(
              parent_board,
              model_player_space(play.displayModel),
            ) {
            Some(host_pos) =>
              steady_nested_board_view(
                dispatch,
                model,
                play,
                parent_board,
                host_pos,
              )
            None => flat_board_view(dispatch, model, play)
          }
        None => flat_board_view(dispatch, model, play)
      }
    None => flat_board_view(dispatch, model, play)
  }
}

///|
fn transition_nested_board_view(
  dispatch : @rabbita.Dispatch[AppMsg],
  transition : SpaceTransition,
  play : PlayViewData,
  ease : Double,
) -> @html.Html {
  let (base_board, child_board) = match transition.mode {
    Entering => (transition.fromBoard, transition.toBoard)
    Exiting => (transition.toBoard, transition.fromBoard)
  }
  let base_fit = board_fit_for_layout(play.layout, base_board)
  let child_fit = board_fit_for_layout(play.layout, child_board)
  let (_, _, host_scale) = transition_host_geometry(
    base_board,
    base_fit,
    child_fit,
    transition.hostPosition,
  )
  let scene_scale = transition_camera_scale(transition.mode, host_scale, ease)
  nested_scene_view(
    dispatch,
    base_board,
    child_board,
    play.layout,
    transition.hostPosition,
    scene_scale,
    transition_camera_weight(transition.mode, ease),
    parent_opacity=1.0,
    child_opacity=0.72 + 0.28 * ease,
  )
}

///|
fn play_board_view(
  dispatch : @rabbita.Dispatch[AppMsg],
  model : AppModel,
  play : PlayViewData,
) -> @html.Html {
  match model.spaceTransition {
    Some(transition) =>
      transition_nested_board_view(
        dispatch,
        transition,
        play,
        transition_ease(transition.progress),
      )
    None => nested_parent_board_view(dispatch, model, play)
  }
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
        play_board_view(dispatch, model, play),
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
      completion_overlay(model, dispatch),
      help_overlay(model, dispatch),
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
    ],
  )
}
