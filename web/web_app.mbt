///|
fn app_view(
  model : AppModel,
  dispatch : @rabbita.Emit[AppMsg],
  cache : PlayRenderCache,
) -> @html.Html {
  if model.viewMode != Play {
    cache.content = None
  }
  match model.viewMode {
    Menu => menu_view(dispatch, model)
    Play => play_view(dispatch, model, cache)
    Edit => edit_view(dispatch, model)
  }
}

///|
#cfg(target="js")
pub fn mount_app(root_id : String) -> Unit {
  let cache : PlayRenderCache = { content: None, nextMemoKey: 0, }
  @rabbita.elmish(
    model=initial_app_model(
      initial_viewport(),
      load_saved_levels(),
      load_completed_levels(),
    ),
    update=app_update,
    view=(model, dispatch) => app_view(model, dispatch, cache),
    subscriptions=app_subscriptions,
  ).mount(root_id)
}
