///|
fn no_cmd(model : AppModel) -> (@rabbita.Cmd, AppModel) {
  (@rabbita.none, model)
}

///|
fn with_cmd(model : AppModel, cmd : @rabbita.Cmd) -> (@rabbita.Cmd, AppModel) {
  (cmd, model)
}

///|
fn page_class(model : AppModel) -> String {
  if model.darkMode {
    "dark game-shell min-h-screen text-stone-900 dark:text-stone-100"
  } else {
    "game-shell min-h-screen text-stone-900 dark:text-stone-100"
  }
}

///|
fn current_level(model : AppModel) -> Level {
  current_or_editor_level(model)
}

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
  } else {
    if dense {
      "border border-stone-300/70 bg-white/60 px-3 py-2 text-left text-xs font-semibold text-stone-700 dark:border-stone-700 dark:bg-stone-900/40 dark:text-stone-200"
    } else {
      "border border-stone-300/70 bg-white/60 px-4 py-3 text-left text-sm font-semibold text-stone-700 dark:border-stone-700 dark:bg-stone-900/40 dark:text-stone-200"
    }
  }
  @html.button(class=class_name, on_click=dispatch(msg), label)
}

///|
fn handle_play_keydown(
  model : AppModel,
  keyboard : @common.Keyboard,
) -> AppModel {
  let action = key_control_action(
    keyboard.key(),
    keyboard.ctrl_key(),
    keyboard.meta_key(),
    model.gameModel.snapshot.isSolved,
    model.showBackups,
  )
  if model.showBackups {
    if action == key_action_close_backups() {
      { ..model, showBackups: false }
    } else {
      model
    }
  } else if action == key_action_undo() {
    with_live_game(model, undo(model.gameModel))
  } else if action == key_action_reset() {
    with_live_game(model, reset_level(current_level(model)))
  } else if action == key_action_open_backups() {
    { ..model, showBackups: true }
  } else if action == key_action_open_menu() {
    {
      ..model,
      viewMode: Menu,
      historyIndex: None,
      isPlaying: false,
      showBackups: false,
    }
  } else {
    match key_to_direction(keyboard.key()) {
      Some(dir) if !model.gameModel.snapshot.isSolved =>
        with_live_game(model, update_model(model.gameModel, dir))
      _ => model
    }
  }
}

///|
fn handle_keydown(model : AppModel, keyboard : @common.Keyboard) -> AppModel {
  match model.viewMode {
    Play => handle_play_keydown(model, keyboard)
    _ => model
  }
}

///|
fn replay_tick(model : AppModel) -> AppModel {
  guard model.isPlaying else { model }
  let max_steps = live_move_count(model)
  guard max_steps > 0 else { { ..model, isPlaying: false } }
  match model.historyIndex {
    None => { ..model, historyIndex: Some(0), isPlaying: true }
    Some(step) if step + 1 < max_steps =>
      { ..model, historyIndex: Some(step + 1), isPlaying: true }
    Some(_) => { ..model, historyIndex: None, isPlaying: false }
  }
}

///|
fn notice_dismiss_cmd(
  dispatch : @rabbita.Dispatch[AppMsg],
  model : AppModel,
) -> @rabbita.Cmd {
  match model.notice {
    Some(notice) => @rabbita.delay(dispatch(DismissNotice(notice.id)), 5000)
    None => @rabbita.none
  }
}

///|
fn show_notice(
  dispatch : @rabbita.Dispatch[AppMsg],
  model : AppModel,
  tone : NoticeTone,
  text : String,
  extra_cmd? : @rabbita.Cmd = @rabbita.none,
) -> (@rabbita.Cmd, AppModel) {
  let next = set_notice(model, tone, text)
  with_cmd(next, @rabbita.batch([extra_cmd, notice_dismiss_cmd(dispatch, next)]))
}

///|
fn import_replay(
  dispatch : @rabbita.Dispatch[AppMsg],
  model : AppModel,
  text : String,
) -> (@rabbita.Cmd, AppModel) {
  match load_replay(text) {
    None => show_notice(dispatch, model, Error, "Failed to parse replay JSON.")
    Some(replay) => {
      let target_level = match find_level(replay.levelId) {
        Some(level) => Some(level)
        None if model.editor.level.id == replay.levelId =>
          Some(model.editor.level)
        None => None
      }
      match target_level {
        Some(level) => {
          let imported = with_game(model, apply_replay(level, replay.moves))
          no_cmd(
            clear_notice({
              ..imported,
              viewMode: Play,
              historyIndex: if replay.moves.length() > 0 {
                Some(0)
              } else {
                None
              },
              isPlaying: replay.moves.length() > 0,
              showBackups: false,
              hoveredBoxId: None,
            }),
          )
        }
        None =>
          show_notice(
            dispatch,
            model,
            Error,
            "Cannot load replay: the referenced level is not available in the campaign or current editor draft.",
          )
      }
    }
  }
}

///|
fn import_level(
  dispatch : @rabbita.Dispatch[AppMsg],
  model : AppModel,
  text : String,
) -> (@rabbita.Cmd, AppModel) {
  match load_level(text) {
    None => show_notice(dispatch, model, Error, "Failed to parse level JSON.")
    Some(level) => {
      let level = normalize_editor_level(level)
      show_notice(
        dispatch,
        set_editor_level(model, level),
        Success,
        "Level imported into the editor.",
      )
    }
  }
}

///|
fn app_update(
  dispatch : @rabbita.Dispatch[AppMsg],
  msg : AppMsg,
  model : AppModel,
) -> (@rabbita.Cmd, AppModel) {
  match msg {
    SelectLevel(level_id) =>
      match find_level(level_id) {
        Some(level) =>
          no_cmd(
            clear_notice({
              ..with_live_game(model, reset_level(level)),
              viewMode: Play,
              hoveredBoxId: None,
              showBackups: false,
            }),
          )
        None => no_cmd(model)
      }
    OpenMenu =>
      no_cmd(
        clear_notice({
          ..model,
          viewMode: Menu,
          historyIndex: None,
          isPlaying: false,
          showBackups: false,
        }),
      )
    OpenEditor => no_cmd(clear_notice({ ..model, viewMode: Edit }))
    OpenEditorFromPlay =>
      no_cmd(
        set_editor_level(
          { ..model, viewMode: Edit },
          editor_from_live_board(model),
        ),
      )
    ReturnFromEditor => no_cmd(clear_notice({ ..model, viewMode: Menu }))
    ToggleDarkMode => no_cmd({ ..model, darkMode: !model.darkMode })
    DismissNotice(notice_id) => no_cmd(dismiss_notice(model, notice_id))
    SetHoveredBox(box_id) => no_cmd({ ..model, hoveredBoxId: box_id })
    ViewportChanged(viewport) => no_cmd({ ..model, viewport, })
    KeyDown(keyboard) => no_cmd(handle_keydown(model, keyboard))
    CreateBackup =>
      show_notice(
        dispatch,
        with_game(model, create_backup(model.gameModel, now_millis())),
        Success,
        "Backup created.",
      )
    RestoreBackup(timestamp) =>
      no_cmd(
        clear_notice({
          ..with_live_game(model, restore_backup(model.gameModel, timestamp)),
          showBackups: false,
        }),
      )
    OpenBackups => no_cmd({ ..model, showBackups: true })
    CloseBackups => no_cmd({ ..model, showBackups: false })
    UndoMove =>
      no_cmd(clear_notice(with_live_game(model, undo(model.gameModel))))
    ResetLevelMsg =>
      no_cmd(
        clear_notice(with_live_game(model, reset_level(current_level(model)))),
      )
    ExportReplay => {
      let replay = save_replay(
        model.gameModel.snapshot.levelId,
        now_millis(),
        model_input_history(model.gameModel),
      )
      show_notice(
        dispatch,
        model,
        Success,
        "Replay exported.",
        extra_cmd=download_text(replay_export_name(model), replay),
      )
    }
    ImportReplay =>
      with_cmd(
        clear_notice(model),
        pick_text_file(loaded=text => dispatch(ReplayImportLoaded(text)), failed=err => {
          dispatch(ReplayImportFailed(err))
        }),
      )
    ReplayImportLoaded(text) => import_replay(dispatch, model, text)
    ReplayImportFailed(err) =>
      show_notice(dispatch, model, Error, "Replay import failed: \{err}")
    ReplayToStart =>
      if live_move_count(model) > 0 {
        no_cmd({ ..model, historyIndex: Some(0), isPlaying: false })
      } else {
        no_cmd(model)
      }
    ReplaySeek(value) => no_cmd(replay_seek(model, value))
    ReplayStepPrev => no_cmd(replay_step_prev(model))
    ReplayStepNext => no_cmd(replay_step_next(model))
    ReplayToLive => no_cmd({ ..model, historyIndex: None, isPlaying: false })
    ToggleReplay =>
      if live_move_count(model) == 0 {
        no_cmd(model)
      } else if model.isPlaying {
        no_cmd({ ..model, isPlaying: false })
      } else if model.historyIndex is None {
        no_cmd({ ..model, historyIndex: Some(0), isPlaying: true })
      } else {
        no_cmd({ ..model, isPlaying: true })
      }
    ReplayTick => no_cmd(replay_tick(model))
    RestoreHistory =>
      match model.historyIndex {
        Some(index) =>
          no_cmd(
            clear_notice(
              with_live_game(model, jump_to_history(model.gameModel, index)),
            ),
          )
        None => no_cmd(model)
      }
    EditorSetName(name) =>
      no_cmd(apply_editor_change(model, level => { ..level, name, }))
    EditorSetDescription(description) =>
      no_cmd(apply_editor_change(model, level => { ..level, description, }))
    EditorResize(dim, value) =>
      no_cmd(
        apply_editor_change(model, level => {
          let fallback = dim.run(level.width, level.height)
          Level::resize_level(level, dim, parse_int_or(value, fallback))
        }),
      )
    EditorInsert(dim, offset) =>
      no_cmd(
        apply_editor_change(model, level => {
          Level::insert_grid(level, dim, offset)
        }),
      )
    EditorDelete(dim) =>
      no_cmd(
        apply_editor_change(model, level => Level::delete_grid(level, dim)),
      )
    EditorSetTool(tool) =>
      no_cmd(clear_notice({ ..model, editor: { ..model.editor, tool, } }))
    EditorSetBuilder(value) =>
      no_cmd(
        clear_notice({
          ..model,
          editor: { ..model.editor, builder: editor_builder_from_value(value) },
        }),
      )
    EditorSetAtomName(atom_name) =>
      no_cmd(
        clear_notice({
          ..model,
          editor: { ..model.editor, atomName: atom_name },
        }),
      )
    EditorApplyCell(pos) =>
      no_cmd(
        apply_editor_change(model, level => {
          Level::update_cell(
            level,
            pos,
            model.editor.tool,
            selected_kind(model.editor),
          )
        }),
      )
    EditorUndo => no_cmd(clear_notice(editor_undo(model)))
    EditorPlayLevel =>
      no_cmd(
        clear_notice({
          ..with_live_game(model, reset_level(model.editor.level)),
          viewMode: Play,
          hoveredBoxId: None,
          showBackups: false,
        }),
      )
    SaveEditorLevel => {
      let custom_levels = upsert_custom_level(
        model.customLevels,
        model.editor.level,
      )
      show_notice(
        dispatch,
        { ..model, customLevels: custom_levels },
        Success,
        "Saved to custom levels.",
        extra_cmd=persist_saved_levels(custom_levels),
      )
    }
    PlayCustomLevel(level_id) =>
      match find_custom_level(model.customLevels, level_id) {
        Some(level) => {
          let next = set_editor_level(model, level)
          no_cmd(
            clear_notice({
              ..with_live_game(next, reset_level(level)),
              viewMode: Play,
              hoveredBoxId: None,
              showBackups: false,
            }),
          )
        }
        None => show_notice(dispatch, model, Error, "Custom level not found.")
      }
    EditCustomLevel(level_id) =>
      match find_custom_level(model.customLevels, level_id) {
        Some(level) =>
          no_cmd(
            clear_notice(set_editor_level({ ..model, viewMode: Edit }, level)),
          )
        None => show_notice(dispatch, model, Error, "Custom level not found.")
      }
    DeleteCustomLevel(level_id) => {
      let custom_levels = delete_custom_level(model.customLevels, level_id)
      show_notice(
        dispatch,
        { ..model, customLevels: custom_levels },
        Success,
        "Custom level deleted.",
        extra_cmd=persist_saved_levels(custom_levels),
      )
    }
    EditorExportLevel =>
      show_notice(
        dispatch,
        model,
        Success,
        "Level exported.",
        extra_cmd=download_text(
          level_export_name(model.editor.level),
          save_level(model.editor.level),
        ),
      )
    EditorImportLevel =>
      with_cmd(
        clear_notice(model),
        pick_text_file(loaded=text => dispatch(EditorImportLoaded(text)), failed=err => {
          dispatch(EditorImportFailed(err))
        }),
      )
    EditorImportLoaded(text) => import_level(dispatch, model, text)
    EditorImportFailed(err) =>
      show_notice(dispatch, model, Error, "Level import failed: \{err}")
  }
}

///|
fn app_subscriptions(
  dispatch : @rabbita.Dispatch[AppMsg],
  model : AppModel,
) -> @sub.Sub {
  let subs : Array[@sub.Sub] = [
    @sub.on_resize(dispatch.map(viewport => ViewportChanged(viewport))),
  ]
  if model.viewMode == Play {
    subs.push(@sub.on_key_down(dispatch.map(keyboard => KeyDown(keyboard))))
  }
  if model.isPlaying {
    subs.push(@sub.every(300, dispatch(ReplayTick)))
  }
  @sub.batch(subs)
}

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

///|
fn replay_controls(
  dispatch : @rabbita.Dispatch[AppMsg],
  replay : ReplayProjection,
  current_step : Int,
  is_playing : Bool,
  dense? : Bool = false,
) -> @html.Html {
  let total_steps = replay.liveMoveCount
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
        if replay.isHistoryView {
          @html.span(class="text-xs text-stone-500 dark:text-stone-400", "history")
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
        play_panel_button(dispatch, ReplayToStart, "Start", dense=dense),
        play_panel_button(dispatch, ReplayStepPrev, "Prev", dense=dense),
        play_panel_button(
          dispatch,
          ToggleReplay,
          if is_playing {
            "Pause"
          } else {
            "Play"
          },
          primary=true,
          dense=dense,
        ),
        play_panel_button(dispatch, ReplayStepNext, "Next", dense=dense),
        play_panel_button(dispatch, ReplayToLive, "Live", dense=dense),
        if replay.isHistoryView {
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
  board : BoardProjection,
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
      board_sidebar_terms(board, hovered_box_id),
    ),
  ])
}

///|
fn play_objective_card(
  play : PlayViewData,
  compact? : Bool = false,
) -> @html.Html {
  let shell_class = if compact {
    "game-sidebar-card flex h-full min-w-[316px] max-w-[344px] flex-col p-4"
  } else {
    "game-sidebar-card flex min-h-0 flex-col p-4"
  }
  @html.section(class=shell_class, [
    @html.div(
      class="min-h-0 flex-1 overflow-auto",
      board_sidebar_goals(play.liveBoard),
    ),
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
  let board_padding = if play.layout.shortHeight {
    "py-1"
  } else {
    "py-2"
  }
  @html.section(
    class=stage_class,
    style=["grid-template-rows: minmax(0, 1fr) auto;"],
    [
      @html.div(
        class="flex min-h-0 items-center justify-center overflow-hidden \{board_padding}",
        board_grid_view(
          play.displayBoard,
          model.hoveredBoxId,
          dispatch,
          fit=Some(play.layout.boardFit),
        ),
      ),
      @html.div(
        class="shrink-0",
        style=["min-height: \{play.layout.replayHeight}px;"],
        replay_controls(
          dispatch,
          play.replay,
          play.currentStep,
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
            play_context_card(play.displayBoard, model.hoveredBoxId),
            play_objective_card(play),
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
              play.displayBoard,
              model.hoveredBoxId,
              compact=true,
            ),
            play_objective_card(play, compact=true),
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

///|
fn app_view(
  dispatch : @rabbita.Dispatch[AppMsg],
  model : AppModel,
) -> @html.Html {
  match model.viewMode {
    Menu => menu_view(dispatch, model)
    Play => play_view(dispatch, model)
    Edit => edit_view(dispatch, model)
  }
}

///|
fn app_root() -> @rabbita.Cell {
  @rabbita.cell(
    model=initial_app_model(),
    update=app_update,
    view=app_view,
    subscriptions=app_subscriptions,
  )
}

///|
#cfg(target="js")
pub fn mount_app(root_id : String) -> Unit {
  @rabbita.new(app_root()).mount(root_id)
}
