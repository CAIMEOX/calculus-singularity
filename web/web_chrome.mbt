///|
fn toolbar_icon_button(
  dispatch : @rabbita.Dispatch[AppMsg],
  msg : AppMsg,
  symbol : String,
  label : String,
  primary? : Bool = false,
  muted? : Bool = false,
) -> @html.Html {
  let class_name = if muted {
    "flex h-11 w-11 items-center justify-center border border-stone-200 bg-stone-100/70 text-stone-400 dark:border-stone-800 dark:bg-stone-900/30 dark:text-stone-600"
  } else if primary {
    "flex h-11 w-11 items-center justify-center border border-stone-900 bg-stone-900 text-white dark:border-stone-100 dark:bg-stone-100 dark:text-stone-900"
  } else {
    "flex h-11 w-11 items-center justify-center border border-stone-300/70 bg-white/60 text-stone-700 dark:border-stone-700 dark:bg-stone-900/40 dark:text-stone-200"
  }
  let attrs = @html.Attrs::build().aria_label(label)
  @html.button(
    class=class_name,
    title=label,
    on_click=dispatch(msg),
    attrs~,
    @html.span(class="text-lg leading-none", symbol),
  )
}
