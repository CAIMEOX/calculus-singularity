///|
fn play_panel_button(
  dispatch : @rabbita.Emit[AppMsg],
  msg : AppMsg,
  label : String,
  primary~ : Bool = false,
  disabled~ : Bool = false,
) -> @html.Html {
  @html.button(
    class=if primary {
      "play-pause-button play-pause-button--primary"
    } else {
      "play-pause-button"
    },
    type_="button",
    disabled~,
    on_click=dispatch(msg),
    label,
  )
}

///|
fn replay_controls(
  dispatch : @rabbita.Emit[AppMsg],
  current_step : Int32,
  total_steps : Int32,
  is_history_view : Bool,
) -> @html.Html {
  if total_steps == 0 {
    @html.p(class="play-replay-empty", "No replay history yet.")
  } else {
    @html.div(class="play-replay-controls", [
      @html.label(
        for_="play-replay-step",
        "Step \{current_step} of \{total_steps}",
      ),
      @html.input(
        id="play-replay-step",
        input_type=Range,
        class="play-replay-slider",
        min=0,
        max=total_steps,
        value="\{current_step}",
        on_input=dispatch.map(value => ReplaySeek(value)),
      ),
      @html.div(class="play-replay-buttons", [
        play_panel_button(dispatch, ReplayToStart, "Start"),
        play_panel_button(dispatch, ReplayStepPrev, "Prev"),
        play_panel_button(dispatch, ToggleReplay, "Play", primary=true),
        play_panel_button(dispatch, ReplayStepNext, "Next"),
        play_panel_button(dispatch, ReplayToLive, "Live"),
      ]),
      if is_history_view {
        play_panel_button(dispatch, RestoreHistory, "Restore here")
      } else {
        @html.nothing
      },
    ])
  }
}
