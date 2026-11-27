///|
fn play_dialog_id(model : AppModel) -> String? {
  guard model.viewMode == Play else { return None }
  if model.showLevelComplete {
    Some("play-completion-dialog")
  } else if model.showHelp {
    Some("play-help-dialog")
  } else if model.showBackups {
    Some("play-backups-dialog")
  } else if model.pauseMenu is Some(_) {
    Some("play-pause-dialog")
  } else {
    None
  }
}

///|
fn play_overlay_open(model : AppModel) -> Bool {
  play_dialog_id(model) is Some(_)
}

///|
fn sync_play_dialog_focus(previous : AppModel, next : AppModel) -> @rabbita.Cmd {
  guard next.viewMode == Play else { return @rabbita.none }
  let before = play_dialog_id(previous)
  let after = play_dialog_id(next)
  guard before != after ||
    (after == Some("play-pause-dialog") && previous.pauseMenu != next.pauseMenu) else {
    return @rabbita.none
  }
  let focus_id = after.unwrap_or("play-menu-trigger")
  @cmd.custom_cmd(_ => focus_play_dialog(focus_id), kind=@cmd.after_render)
}

///|
#cfg(target="js")
extern "js" fn focus_play_dialog(id : String) -> Unit =
  #| (id) => {
  #|   const element = document.getElementById(id);
  #|   if (!element) return;
  #|   if (element instanceof HTMLDialogElement && !element.open) element.showModal();
  #|   (element.querySelector('button') ?? element).focus({ preventScroll: true });
  #| }

///|
fn pause_menu_view(
  dispatch : @rabbita.Emit[AppMsg],
  model : AppModel,
  play : PlayViewData,
) -> @html.Html {
  guard play_dialog_id(model) == Some("play-pause-dialog") &&
    model.pauseMenu is Some(page) else {
    return @html.nothing
  }
  let title = match page {
    PauseActions => "Paused"
    PauseReplay => "Replay"
  }
  let contents = match page {
    PauseActions => pause_actions_view(dispatch, model, play)
    PauseReplay => pause_replay_view(dispatch, play)
  }
  @html.dialog(
    id="play-pause-dialog",
    class="play-pause-dialog",
    on_cancel=dispatch(ClosePauseMenu),
    attrs=@html.Attrs::build().aria_labelledby("play-pause-title"),
    [
      @html.header(class="play-pause-header", [
        @html.h2(id="play-pause-title", class="display-font", title),
        @html.p(current_level_name(model)),
      ]),
      match model.notice {
        Some(notice) =>
          @html.p(
            class=if notice.tone is Error {
              "play-pause-notice play-pause-notice--error"
            } else {
              "play-pause-notice"
            },
            attrs=@html.Attrs::build().attribute("role", "status"),
            notice.text,
          )
        None => @html.nothing
      },
      contents,
    ],
  )
}

///|
fn pause_actions_view(
  dispatch : @rabbita.Emit[AppMsg],
  model : AppModel,
  play : PlayViewData,
) -> @html.Html {
  @html.div(class="play-pause-actions", [
    play_panel_button(dispatch, ClosePauseMenu, "Resume", primary=true),
    @html.div(class="play-pause-grid", [
      play_panel_button(
        dispatch,
        UndoMove,
        "Undo",
        disabled=play.totalSteps == 0,
      ),
      play_panel_button(dispatch, ResetLevelMsg, "Restart"),
      play_panel_button(dispatch, OpenPauseReplay, "Replay"),
      play_panel_button(dispatch, OpenBackups, "Backups"),
      play_panel_button(dispatch, OpenHelp, "Controls"),
      play_panel_button(
        dispatch,
        ToggleDarkMode,
        if model.darkMode {
          "Light mode"
        } else {
          "Dark mode"
        },
      ),
      play_panel_button(dispatch, OpenEditorFromPlay, "Edit level"),
      play_panel_button(dispatch, OpenMenu, "Level select"),
    ]),
    @html.details(class="play-pause-details", [
      @html.summary("Level details"),
      @html.p(current_level_description(model)),
      board_goal_summary(play.displayModel),
    ]),
  ])
}

///|
fn pause_replay_view(
  dispatch : @rabbita.Emit[AppMsg],
  play : PlayViewData,
) -> @html.Html {
  @html.div(class="play-pause-actions", [
    play_panel_button(dispatch, OpenPauseMenu, "Back"),
    replay_controls(
      dispatch,
      play.currentStep,
      play.totalSteps,
      play.isHistoryView,
    ),
    @html.div(class="play-pause-grid", [
      play_panel_button(dispatch, ImportReplay, "Import replay"),
      play_panel_button(dispatch, ExportReplay, "Export replay"),
    ]),
  ])
}
