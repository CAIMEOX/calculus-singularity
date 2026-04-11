///|
let empty_children : Array[@html.Html] = []

///|
fn board_grid_view(
  game : GameModel,
  hovered_box_id : String?,
  dispatch : @rabbita.Dispatch[AppMsg],
  fit? : BoardFit? = None,
  motion? : BoardMotion? = None,
  frameless? : Bool = false,
  show_player? : Bool = true,
) -> @html.Html {
  board_grid_shell(
    game,
    board_overlay_view(game, hovered_box_id, dispatch, motion, show_player~),
    fit~,
    frameless~,
  )
}
