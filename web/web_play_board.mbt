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
fn nested_scene_view(
  dispatch : @rabbita.Dispatch[AppMsg],
  plan : NestedScenePlan,
) -> @html.Html {
  @html.div(
    class="relative flex h-full min-h-0 w-full items-center justify-center overflow-hidden",
    [
      @html.div(
        class="absolute inset-0",
        style=[
          "transform: \{camera_transform(plan.hostX, plan.hostY, plan.sceneScale, plan.sceneWeight)};",
        ],
        [
          transition_board_view(
            dispatch,
            plan.parentBoard,
            plan.parentFit,
            opacity=plan.parentOpacity,
            show_player=false,
          ),
          transition_board_view(
            dispatch,
            plan.childBoard,
            plan.childFit,
            opacity=plan.childOpacity,
            transform=Some(
              transition_transform(plan.hostX, plan.hostY, plan.hostScale),
            ),
            motion=plan.childMotion,
            frameless=true,
          ),
        ],
      ),
    ],
  )
}

///|
fn play_board_scene_view(
  dispatch : @rabbita.Dispatch[AppMsg],
  model : AppModel,
  play : PlayViewData,
) -> @html.Html {
  match derive_play_board_plan(model, play) {
    Flat(plan) =>
      board_grid_view(
        plan.board,
        model.hoveredBoxId,
        dispatch,
        fit=Some(plan.fit),
        motion=plan.motion,
      )
    Nested(plan) => nested_scene_view(dispatch, plan)
  }
}
