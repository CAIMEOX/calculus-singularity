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
