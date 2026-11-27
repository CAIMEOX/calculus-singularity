///|
fn play_view(
  dispatch : @rabbita.Emit[AppMsg],
  model : AppModel,
  cache : PlayRenderCache,
) -> @html.Html {
  let content = cache.scene(model)
  let play = derive_play_view(model, content.game)
  let attrs = @html.Attrs::build()
  if play_overlay_open(model) {
    ignore(attrs.attribute("inert", ""))
  }
  @html.div(class="game-play-screen", [
    @html.main_(class="play-stage", attrs~, [
      @html.h1(class="sr-only", current_level_name(model)),
      play_board_scene_view(dispatch, model, play, cache, content),
      @html.button(
        id="play-menu-trigger",
        class="play-menu-trigger",
        type_="button",
        on_click=dispatch(OpenPauseMenu),
        [@html.span("Menu"), @html.kbd("Esc")],
      ),
      if play.isHistoryView {
        @html.span(
          class="play-replay-caption",
          "Replay \{play.currentStep}/\{play.totalSteps}",
        )
      } else {
        @html.nothing
      },
      play_inspection_view(model, play.displayModel),
    ]),
    pause_menu_view(dispatch, model, play),
    completion_overlay(model, dispatch),
    help_overlay(model, dispatch),
    backup_overlay(model, dispatch),
    if play_dialog_id(model) == Some("play-pause-dialog") {
      @html.nothing
    } else {
      notice_view(model)
    },
  ])
}
