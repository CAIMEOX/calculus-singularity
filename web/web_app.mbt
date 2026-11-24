///|
fn app_view(model : AppModel, dispatch : @rabbita.Emit[AppMsg]) -> @html.Html {
  match model.viewMode {
    Menu => menu_view(dispatch, model)
    Play => play_view(dispatch, model)
    Edit => edit_view(dispatch, model)
  }
}

///|
#cfg(target="js")
pub fn mount_app(root_id : String) -> Unit {
  @rabbita.elmish(
    model=initial_app_model(
      initial_viewport(),
      load_saved_levels(),
      load_completed_levels(),
    ),
    update=app_update,
    view=app_view,
    subscriptions=app_subscriptions,
  ).mount(root_id)
}
