///|
const KEYDOWN_DEDUP_MS = 48

///|
fn stamp_keydown(
  model : AppModel,
  keyboard : @common.Keyboard,
  now : Int32,
) -> AppModel {
  { ..model, lastHandledKey: Some(keyboard.key()), lastHandledKeyAt: now, }
}

///|
fn is_duplicate_keydown(
  model : AppModel,
  keyboard : @common.Keyboard,
  now : Int32,
) -> Bool {
  guard !keyboard.repeat() else { return true }
  match model.lastHandledKey {
    Some(key) =>
      key == keyboard.key() &&
      now - model.lastHandledKeyAt >= 0 &&
      now - model.lastHandledKeyAt < KEYDOWN_DEDUP_MS
    None => false
  }
}

///|
fn open_pause_menu(model : AppModel, page : PausePage) -> AppModel {
  { ..model, pauseMenu: Some(page), isPlaying: false, boardHover: None, }
}

///|
fn handle_play_escape(model : AppModel) -> AppModel {
  if model.showLevelComplete {
    { ..model, showLevelComplete: false, }
  } else if model.showHelp {
    { ..model, showHelp: false, }
  } else if model.showBackups {
    { ..model, showBackups: false, }
  } else if model.pauseMenu is Some(_) {
    { ..model, pauseMenu: None, }
  } else {
    open_pause_menu(model, PauseActions)
  }
}

///|
fn handle_play_keydown(
  model : AppModel,
  keyboard : @common.Keyboard,
) -> AppModel {
  let now = now_millis()
  guard !is_duplicate_keydown(model, keyboard, now) else { return model }
  let model = stamp_keydown(model, keyboard, now)
  let key = keyboard.key()
  if key == "Escape" {
    return handle_play_escape(model)
  }
  if model.showBackups && (key == "b" || key == "B") {
    return { ..model, showBackups: false, }
  }
  guard !play_overlay_open(model) else { return model }
  match
    key_control_action(
      key,
      keyboard.ctrl_key(),
      keyboard.meta_key(),
      model_is_solved(model.gameModel),
      false,
    ) {
    Undo => with_live_game(model, undo(model.gameModel))
    Reset => with_live_game(model, reset_level(current_level(model)))
    OpenBackups => { ..model, showBackups: true, isPlaying: false, }
    None =>
      match key_to_direction(key) {
        Some(dir) if !model_is_solved(model.gameModel) =>
          with_live_game(model, update_model(model.gameModel, dir))
        _ => model
      }
    _ => model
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
  guard max_steps > 0 else { { ..model, isPlaying: false, } }
  match model.historyIndex {
    None => { ..model, historyIndex: Some(0), isPlaying: true, }
    Some(step) if step + 1 < max_steps =>
      { ..model, historyIndex: Some(step + 1), isPlaying: true, }
    Some(_) => { ..model, historyIndex: None, isPlaying: false, }
  }
}

///|
fn notice_dismiss_cmd(
  dispatch : @rabbita.Emit[AppMsg],
  model : AppModel,
) -> @rabbita.Cmd {
  match model.notice {
    Some(notice) => @rabbita.delay(dispatch(DismissNotice(notice.id)), 5000)
    None => @rabbita.none
  }
}

///|
fn show_notice(
  dispatch : @rabbita.Emit[AppMsg],
  model : AppModel,
  tone : NoticeTone,
  text : String,
  extra_cmd~ : @rabbita.Cmd = @rabbita.none,
) -> (@rabbita.Cmd, AppModel) {
  let next = set_notice(model, tone, text)
  with_cmd(
    next,
    @rabbita.batch([extra_cmd, notice_dismiss_cmd(dispatch, next)]),
  )
}

///|
fn import_replay(
  dispatch : @rabbita.Emit[AppMsg],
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
              pauseMenu: None,
              boardHover: None,
              boardPin: None,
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
  dispatch : @rabbita.Emit[AppMsg],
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
fn finalize_update(
  prev : AppModel,
  result : (@rabbita.Cmd, AppModel),
  msg : AppMsg,
) -> (@rabbita.Cmd, AppModel) {
  let (cmd, next) = result
  let next = match msg {
    AnimationFrame(_) => next
    RouteChanged(_)
    | ResetLevelMsg
    | RestoreBackup(_)
    | ReplayImportLoaded(_) if !physical_equal(prev.gameModel, next.gameModel) =>
      clear_scene_motion(next)
    KeyDown(keyboard) if (keyboard.key() == "r" || keyboard.key() == "R") &&
      !physical_equal(prev.gameModel, next.gameModel) =>
      clear_scene_motion(next)
    _ => sync_scene_motion(prev, next, animation_now())
  }
  let completed_now = prev.viewMode == Play &&
    next.viewMode == Play &&
    !model_is_solved(prev.gameModel) &&
    model_is_solved(next.gameModel) &&
    next.historyIndex is None
  let next = if completed_now {
    {
      ..next,
      showLevelComplete: true,
      showBackups: false,
      showHelp: false,
      isPlaying: false,
    }
  } else {
    next
  }
  let persist_cmd = if prev.solvedLevels.length() != next.solvedLevels.length() {
    persist_completed_levels(next.solvedLevels)
  } else {
    @rabbita.none
  }
  let theme_cmd = if prev.darkMode != next.darkMode {
    sync_dark_mode(next.darkMode)
  } else {
    @rabbita.none
  }
  let desired_route = desired_route_path(next)
  let route_changed = desired_route != next.currentRouteUrl
  let next = if route_changed {
    {
      ..next,
      currentRouteUrl: desired_route,
      currentRoutePath: route_path_from_internal_url(desired_route),
    }
  } else {
    next
  }
  let route_cmd = if route_changed {
    @nav.push_url(desired_route)
  } else {
    @rabbita.none
  }
  let focus_cmd = sync_play_dialog_focus(prev, next)
  (@rabbita.batch([cmd, persist_cmd, theme_cmd, route_cmd, focus_cmd]), next)
}

///|
fn app_update(
  model : AppModel,
  msg : AppMsg,
  dispatch : @rabbita.Emit[AppMsg],
) -> (AppModel, @rabbita.Cmd) {
  let (cmd, next) = finalize_update(
    model,
    match msg {
      RouteChanged(url) if model.currentUrl is Some(_) &&
        internal_route_url(url) == model.currentRouteUrl =>
        // The in-app action already applied the game state before pushing the URL.
        no_cmd({ ..model, currentUrl: Some(url), })
      RouteChanged(url) => no_cmd(route_model(model, url))
      OpenMenu =>
        no_cmd(
          clear_notice({
            ..model,
            viewMode: Menu,
            shareCode: None,
            historyIndex: None,
            isPlaying: false,
            pauseMenu: None,
            showBackups: false,
            showHelp: false,
            showLevelComplete: false,
          }),
        )
      OpenPauseMenu => no_cmd(open_pause_menu(model, PauseActions))
      OpenPauseReplay => no_cmd(open_pause_menu(model, PauseReplay))
      ClosePauseMenu => no_cmd({ ..model, pauseMenu: None, })
      OpenEditor =>
        no_cmd(
          clear_notice({
            ..model,
            viewMode: Edit,
            shareCode: None,
            showHelp: false,
            showLevelComplete: false,
          }),
        )
      OpenEditorFromPlay =>
        no_cmd(
          set_editor_level(
            {
              ..model,
              viewMode: Edit,
              pauseMenu: None,
              showHelp: false,
              showLevelComplete: false,
            },
            editor_from_live_board(model),
          ),
        )
      ReturnFromEditor =>
        no_cmd(
          clear_notice({
            ..model,
            viewMode: Menu,
            shareCode: None,
            showHelp: false,
            showLevelComplete: false,
          }),
        )
      ToggleDarkMode => no_cmd({ ..model, darkMode: !model.darkMode, })
      DismissNotice(notice_id) => no_cmd(dismiss_notice(model, notice_id))
      SetBoardHover(inspection) => no_cmd({ ..model, boardHover: inspection, })
      ToggleBoardPin(inspection) =>
        no_cmd({
          ..model,
          boardHover: None,
          boardPin: if model.boardPin == Some(inspection) {
            None
          } else {
            Some(inspection)
          },
        })
      ViewportChanged(viewport) => no_cmd({ ..model, viewport, })
      BoardViewportChanged(size) =>
        if model.viewMode == Play && model.boardViewport != Some(size) {
          no_cmd({ ..model, boardViewport: Some(size), })
        } else {
          no_cmd(model)
        }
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
      OpenBackups =>
        no_cmd({
          ..model,
          showBackups: true,
          showHelp: false,
          isPlaying: false,
        })
      CloseBackups => no_cmd({ ..model, showBackups: false, })
      OpenHelp =>
        no_cmd({
          ..model,
          showHelp: true,
          showBackups: false,
          showLevelComplete: false,
          isPlaying: false,
        })
      CloseHelp => no_cmd({ ..model, showHelp: false, })
      CloseLevelComplete => no_cmd({ ..model, showLevelComplete: false, })
      AdvanceToNextLevel =>
        match next_campaign_level(model) {
          Some(level) =>
            no_cmd(
              clear_notice({
                ..with_live_game(model, reset_level(level)),
                viewMode: Play,
                showBackups: false,
                showHelp: false,
                showLevelComplete: false,
              }),
            )
          None =>
            no_cmd(
              clear_notice({
                ..model,
                viewMode: Menu,
                historyIndex: None,
                isPlaying: false,
                pauseMenu: None,
                showBackups: false,
                showHelp: false,
                showLevelComplete: false,
              }),
            )
        }
      UndoMove =>
        no_cmd(clear_notice(with_live_game(model, undo(model.gameModel))))
      ResetLevelMsg =>
        no_cmd(
          clear_notice(with_live_game(model, reset_level(current_level(model)))),
        )
      ExportReplay => {
        let replay = save_replay(
          model_level_id(model.gameModel),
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
          no_cmd({ ..model, historyIndex: Some(0), isPlaying: false, })
        } else {
          no_cmd(model)
        }
      ReplaySeek(value) => no_cmd(replay_seek(model, value))
      ReplayStepPrev => no_cmd(replay_step_prev(model))
      ReplayStepNext => no_cmd(replay_step_next(model))
      ReplayToLive => no_cmd({ ..model, historyIndex: None, isPlaying: false, })
      ToggleReplay =>
        if live_move_count(model) == 0 {
          no_cmd(model)
        } else if model.isPlaying {
          no_cmd({ ..model, isPlaying: false, })
        } else if model.historyIndex is None {
          no_cmd({
            ..model,
            historyIndex: Some(0),
            isPlaying: true,
            pauseMenu: None,
          })
        } else {
          no_cmd({ ..model, isPlaying: true, pauseMenu: None, })
        }
      ReplayTick => no_cmd(replay_tick(model))
      AnimationFrame(timestamp) =>
        no_cmd(step_play_animations(model, timestamp))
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
      EditorSelectSpace(space_id) =>
        no_cmd(
          clear_notice({
            ..model,
            editor: { ..model.editor, activeSpace: space_id, },
          }),
        )
      EditorAddSpace => {
        let prev = model.editor.level
        let next = Level::add_space(prev)
        no_cmd({
          ..model,
          notice: None,
          shareCode: None,
          editor: {
            ..model.editor,
            level: next,
            activeSpace: Level::space_count(next) - 1,
            history: @list.cons(prev, model.editor.history),
          },
        })
      }
      EditorSetOpeningOffset(side, value) =>
        no_cmd(
          apply_editor_change(model, level => {
            let current = match side {
              TopSide => editor_space(model.editor).openings.top
              RightSide => editor_space(model.editor).openings.right
              BottomSide => editor_space(model.editor).openings.bottom
              LeftSide => editor_space(model.editor).openings.left
            }
            Level::set_space_opening(
              level,
              editor_space_id(model.editor),
              side,
              updated_opening(current, offset=parse_opening_offset(value)),
            )
          }),
        )
      EditorSetOpeningPortal(side, value) =>
        no_cmd(
          apply_editor_change(model, level => {
            let current = match side {
              TopSide => editor_space(model.editor).openings.top
              RightSide => editor_space(model.editor).openings.right
              BottomSide => editor_space(model.editor).openings.bottom
              LeftSide => editor_space(model.editor).openings.left
            }
            Level::set_space_opening(
              level,
              editor_space_id(model.editor),
              side,
              updated_opening(current, via_portal=value.trim().to_owned()),
            )
          }),
        )
      EditorResize(dim, value) =>
        no_cmd(
          apply_editor_change(model, level => {
            let space = editor_space(model.editor)
            let fallback = dim.run(space.width, space.height)
            Level::resize_space(
              level,
              editor_space_id(model.editor),
              dim,
              parse_int_or(value, fallback),
            )
          }),
        )
      EditorInsert(dim, offset) =>
        no_cmd(
          apply_editor_change(model, level => {
            Level::insert_space_grid(
              level,
              editor_space_id(model.editor),
              dim,
              offset,
            )
          }),
        )
      EditorDelete(dim) =>
        no_cmd(
          apply_editor_change(model, level => {
            Level::delete_space_grid(level, editor_space_id(model.editor), dim)
          }),
        )
      EditorSetTool(tool) =>
        no_cmd(clear_notice({ ..model, editor: { ..model.editor, tool, }, }))
      EditorSetBuilder(value) => {
        let builder = editor_builder_from_value(value)
        let formula_text = if builder_supports_formula_input(builder) {
          if builder_supports_formula_input(model.editor.builder) {
            model.editor.formulaText
          } else {
            default_formula_text(builder)
          }
        } else {
          model.editor.formulaText
        }
        no_cmd(
          clear_notice({
            ..model,
            editor: { ..model.editor, builder, formulaText: formula_text, },
          }),
        )
      }
      EditorSetAtomName(atom_name) =>
        no_cmd(
          clear_notice({
            ..model,
            editor: { ..model.editor, atomName: atom_name, },
          }),
        )
      EditorSetSpaceIndex(space_index_text) =>
        no_cmd(
          clear_notice({
            ..model,
            editor: { ..model.editor, spaceIndexText: space_index_text, },
          }),
        )
      EditorSetFormulaText(formula_text) =>
        no_cmd(
          clear_notice({
            ..model,
            editor: { ..model.editor, formulaText: formula_text, },
          }),
        )
      EditorApplyCell(pos) =>
        match selected_entity_kind(model.editor) {
          Some(kind) =>
            no_cmd(
              apply_editor_change(model, level => {
                Level::update_space_cell(
                  level,
                  editor_space_id(model.editor),
                  pos,
                  model.editor.tool,
                  kind,
                )
              }),
            )
          None =>
            show_notice(
              dispatch,
              model,
              Error,
              "Invalid piece input. Use A -> B, A & B, A | B, !A, or a non-negative space index.",
            )
        }
      EditorUndo => no_cmd(clear_notice(editor_undo(model)))
      EditorPlayLevel =>
        no_cmd(
          clear_notice({
            ..with_live_game(model, reset_level(model.editor.level)),
            viewMode: Play,
            showBackups: false,
            showHelp: false,
            showLevelComplete: false,
          }),
        )
      ShareEditorLevel => {
        let share_code = save_shared_level(model.editor.level)
        let share_url = share_absolute_url(model, share_code)
        with_cmd(
          clear_notice({ ..model, shareCode: Some(share_code), }),
          @clipboard.copy(Text(share_url), copied=dispatch(ShareLinkCopied), failed=err => {
            dispatch(ShareLinkCopyFailed(err))
          }),
        )
      }
      ShareLinkCopied =>
        show_notice(dispatch, model, Success, "Share link copied.")
      ShareLinkCopyFailed(err) =>
        show_notice(
          dispatch,
          model,
          Error,
          "Clipboard failed (\{err}). Copy the share link from the address bar.",
        )
      SaveEditorLevel => {
        let custom_levels = upsert_custom_level(
          model.customLevels,
          model.editor.level,
        )
        show_notice(
          dispatch,
          { ..model, customLevels: custom_levels, shareCode: None, },
          Success,
          "Saved to custom levels.",
          extra_cmd=persist_saved_levels(custom_levels),
        )
      }
      DeleteCustomLevel(level_id) => {
        let custom_levels = delete_custom_level(model.customLevels, level_id)
        show_notice(
          dispatch,
          { ..model, customLevels: custom_levels, },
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
    },
    msg,
  )
  (next, cmd)
}

///|
fn app_subscriptions(
  model : AppModel,
  dispatch : @rabbita.Emit[AppMsg],
) -> @sub.Sub {
  let subs : Array[@sub.Sub] = [
    @sub.on_url_changed(dispatch.map(url => RouteChanged(url))),
    @sub.on_url_request(request => {
      match request {
        Internal(url) => @nav.push_url(internal_route_url(url))
        External(url) => @nav.load(url)
      }
    }),
    @sub.on_resize(
      dispatch.map(viewport => {
        ViewportChanged({
          width: viewport.width.to_int(),
          height: viewport.height.to_int(),
        })
      }),
    ),
  ]
  if model.viewMode == Play {
    subs.push(@sub.on_key_down(dispatch.map(keyboard => KeyDown(keyboard))))
    subs.push(
      observe_board_viewport(dispatch.map(size => BoardViewportChanged(size))),
    )
  }
  if model.isPlaying {
    subs.push(@sub.every(300, dispatch(ReplayTick)))
  }
  if !model.actorMotions.is_empty() || model.cameraMotion is Some(_) {
    subs.push(
      play_animation_frames(
        dispatch.map(timestamp => AnimationFrame(timestamp)),
      ),
    )
  }
  @sub.batch(subs)
}
