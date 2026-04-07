///|
fn no_cmd(model : AppModel) -> (@rabbita.Cmd, AppModel) {
  (@rabbita.none, model)
}

///|
fn with_cmd(model : AppModel, cmd : @rabbita.Cmd) -> (@rabbita.Cmd, AppModel) {
  (cmd, model)
}

///|
fn page_class(model : AppModel) -> String {
  if model.darkMode {
    "dark game-shell min-h-screen text-stone-900 dark:text-stone-100"
  } else {
    "game-shell min-h-screen text-stone-900 dark:text-stone-100"
  }
}

///|
fn current_level(model : AppModel) -> Level {
  current_or_editor_level(model)
}
