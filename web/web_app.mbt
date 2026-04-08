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
fn app_root() -> (@rabbita.Dispatch[AppMsg], @rabbita.Cell) {
  @rabbita.cell_with_dispatch(
    model=initial_app_model(),
    update=app_update,
    view=app_view,
    subscriptions=app_subscriptions,
  )
}

///|
#cfg(target="js")
pub fn mount_app(root_id : String) -> Unit {
  let (dispatch, root) = app_root()
  let app = @rabbita.new(root)
  app.with_route(url_changed=url => dispatch(RouteChanged(url)), url_request=request => {
    match request {
      Internal(url) => @nav.push_url(route_path_from_url(url))
      External(url) => @nav.load(url)
    }
  })
  app.mount(root_id)
}
