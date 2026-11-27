///|
fn goal_label(target : Target) -> String {
  match target.requiredKind {
    Some(kind) => entity_text(kind)
    None => "Any piece"
  }
}

///|
fn board_goal_summary(game : GameModel) -> @html.Html {
  let targets = model_targets(game)
  if targets.is_empty() {
    @html.nothing
  } else {
    @html.p("Room goals · \{targets.map(goal_label).join(", ")}")
  }
}

///|
fn current_board_inspection(model : AppModel) -> BoardInspection? {
  match model.boardHover {
    Some(_) => model.boardHover
    None => model.boardPin
  }
}

///|
fn board_inspection_text(
  game : GameModel,
  inspection : BoardInspection,
) -> String? {
  match inspection {
    InspectCrate(id) => {
      let boxes = model_boxes(game)
      boxes
      .search_by(box => box.id == id)
      .map(index => {
        let kind = boxes[index].kind
        if kind is SpaceBox(space_id) &&
          @model.model_space_abstraction(game, space_id)
          is Some((parameter, result)) {
          match result {
            Some(result) =>
              "\{entity_text(Term(Implication(parameter, result)))} · Ready"
            None =>
              "Parameter \{entity_text(Term(parameter))} · Combine the room's pieces"
          }
        } else if @model.model_parameter_box(game, model_player_space(game)) ==
          Some(id) {
          "Parameter x · \{entity_text(kind)}"
        } else {
          entity_text(kind)
        }
      })
    }
    InspectGoal(id) => {
      let targets = model_targets(game)
      targets
      .search_by(target => target.id == id)
      .map(index => "Goal · \{goal_label(targets[index])}")
    }
  }
}

///|
fn play_inspection_view(model : AppModel, game : GameModel) -> @html.Html {
  guard !play_overlay_open(model) else { return @html.nothing }
  guard current_board_inspection(model) is Some(inspection) &&
    board_inspection_text(game, inspection) is Some(text) else {
    return @html.nothing
  }
  @html.output(class="play-inspection", text)
}

///|
fn play_inspection_attrs(
  dispatch : @rabbita.Emit[AppMsg],
  inspection : BoardInspection,
  label : String,
) -> @html.Attrs {
  let enter = dispatch(SetBoardHover(Some(inspection)))
  let leave = dispatch(SetBoardHover(None))
  @html.Attrs::build()
  .aria_label(label)
  .on_mouseenter(_ => enter)
  .on_mouseleave(_ => leave)
  .on_focus(_ => enter)
  .on_blur(_ => leave)
}
