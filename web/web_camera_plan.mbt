///|
priv struct FlatBoardPlan {
  board : GameModel
  fit : BoardFit
  motion : BoardMotion?
}

///|
priv struct NestedScenePlan {
  parentBoard : GameModel
  childBoard : GameModel
  parentFit : BoardFit
  childFit : BoardFit
  hostX : Double
  hostY : Double
  hostScale : Double
  sceneScale : Double
  sceneWeight : Double
  parentOpacity : Double
  childOpacity : Double
  childMotion : BoardMotion?
}

///|
priv enum PlayBoardPlan {
  Flat(FlatBoardPlan)
  Nested(NestedScenePlan)
}

///|
fn transition_ease(progress : Double) -> Double {
  if progress < 0.5 {
    4.0 * progress * progress * progress
  } else {
    let f = -2.0 * progress + 2.0
    1.0 - f * f * f / 2.0
  }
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
  let full_focus = (1.0 / host_scale).min(MAX_SPACE_CAMERA_SCALE)
  1.0 + (full_focus - 1.0) * NESTED_SPACE_FOCUS_RATIO
}

///|
fn root_nested_focus_scale(host_scale : Double) -> Double {
  let full_focus = (1.0 / host_scale).min(MAX_SPACE_CAMERA_SCALE)
  1.0 + (full_focus - 1.0) * ROOT_NESTED_SPACE_FOCUS_RATIO
}

///|
fn steady_scene_scale(game : GameModel, host_scale : Double) -> Double {
  if model_player_nesting_depth(game) == 0 &&
    model_parent_space(game, model_player_space(game)) is Some(_) {
    root_nested_focus_scale(host_scale)
  } else {
    transition_focus_scale(host_scale)
  }
}

///|
fn transition_camera_scale(
  mode : SpaceTransitionMode,
  host_scale : Double,
  ease : Double,
  target_scale~ : Double = 1.0,
) -> Double {
  let focus = transition_focus_scale(host_scale)
  match mode {
    Entering => 1.0 + (focus - 1.0) * ease
    Exiting => focus + (target_scale - focus) * ease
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
fn make_nested_scene_plan(
  parent_board : GameModel,
  child_board : GameModel,
  layout : PlayLayout,
  host_pos : Position,
  scene_scale : Double,
  scene_weight : Double,
  parent_opacity~ : Double = 1.0,
  child_opacity~ : Double = 1.0,
  child_motion~ : BoardMotion? = None,
) -> NestedScenePlan {
  let parent_fit = board_fit_for_layout(layout, parent_board)
  let child_fit = board_fit_for_layout(layout, child_board)
  let (host_x, host_y, host_scale) = transition_host_geometry(
    parent_board, parent_fit, child_fit, host_pos,
  )
  {
    parentBoard: parent_board,
    childBoard: child_board,
    parentFit: parent_fit,
    childFit: child_fit,
    hostX: host_x,
    hostY: host_y,
    hostScale: host_scale,
    sceneScale: scene_scale,
    sceneWeight: scene_weight,
    parentOpacity: parent_opacity,
    childOpacity: child_opacity,
    childMotion: child_motion,
  }
}

///|
fn steady_nested_scene_plan(
  model : AppModel,
  play : PlayViewData,
) -> NestedScenePlan? {
  match
    (
      model_parent_space(
        play.displayModel,
        model_player_space(play.displayModel),
      ),
      model_player_host_position(play.displayModel),
    ) {
    (Some(parent_space), Some(host_pos)) =>
      match model_space_view(play.displayModel, parent_space) {
        Some(parent_board) => {
          let child_fit = play.layout.boardFit
          let parent_fit = board_fit_for_layout(play.layout, parent_board)
          let (_, _, host_scale) = transition_host_geometry(
            parent_board, parent_fit, child_fit, host_pos,
          )
          Some(
            make_nested_scene_plan(
              parent_board,
              play.displayModel,
              play.layout,
              host_pos,
              steady_scene_scale(play.displayModel, host_scale),
              1.0,
              child_motion=model.boardMotion,
            ),
          )
        }
        None => None
      }
    _ => None
  }
}

///|
fn transition_nested_scene_plan(
  play : PlayViewData,
  transition : SpaceTransition,
) -> NestedScenePlan {
  let ease = transition_ease(transition.progress)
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
  let exiting_to_root_nested = match transition.mode {
    Exiting =>
      model_player_nesting_depth(transition.toBoard) == 0 &&
      model_parent_space(
        transition.toBoard,
        model_player_space(transition.toBoard),
      )
      is Some(_)
    _ => false
  }
  let exit_target_scale = if exiting_to_root_nested {
    steady_scene_scale(transition.toBoard, host_scale)
  } else {
    1.0
  }
  let parent_opacity = match transition.mode {
    Entering => 1.0 - 0.3 * ease
    Exiting => 0.7 + 0.3 * ease
  }
  let child_opacity = match transition.mode {
    Entering => 0.4 + 0.6 * ease
    Exiting => 1.0 - 0.6 * ease
  }
  make_nested_scene_plan(
    base_board,
    child_board,
    play.layout,
    transition.hostPosition,
    transition_camera_scale(
      transition.mode,
      host_scale,
      ease,
      target_scale=exit_target_scale,
    ),
    transition_camera_weight(transition.mode, ease),
    parent_opacity~,
    child_opacity~,
  )
}

///|
fn derive_play_board_plan(
  model : AppModel,
  play : PlayViewData,
) -> PlayBoardPlan {
  match model.spaceTransition {
    Some(transition) => Nested(transition_nested_scene_plan(play, transition))
    None =>
      match steady_nested_scene_plan(model, play) {
        Some(plan) => Nested(plan)
        None =>
          Flat({
            board: play.displayModel,
            fit: play.layout.boardFit,
            motion: model.boardMotion,
          })
      }
  }
}
