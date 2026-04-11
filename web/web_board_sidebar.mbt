///|
fn board_sidebar_terms(
  game : GameModel,
  hovered_box_id : String?,
) -> @html.Html {
  let term_rows = model_boxes(game)
    .filter(box => !is_wall_kind(box.kind))
    .map(box => {
      let row_class = if hovered_box_id is Some(id) && id == box.id {
        "border border-blue-300/70 bg-blue-50/90 px-4 py-3 dark:border-blue-500/40 dark:bg-blue-950/30"
      } else {
        "border border-stone-200/80 bg-white/75 px-4 py-3 dark:border-stone-800 dark:bg-stone-950/50"
      }
      @html.div(
        class=row_class,
        @html.p(
          class="text-sm font-medium text-stone-900 dark:text-stone-100",
          entity_text(box.kind),
        ),
      )
    })
  if term_rows.length() == 0 {
    @html.div(
      class="border border-dashed border-stone-300/80 px-4 py-5 text-sm text-stone-500 dark:border-stone-700",
      "No terms in context.",
    )
  } else {
    @html.div(class="space-y-2", term_rows)
  }
}

///|
fn board_sidebar_goals(game : GameModel) -> @html.Html {
  if model_is_solved(game) {
    @html.div(
      class="border border-emerald-300/80 bg-emerald-50/90 px-4 py-4 text-sm font-semibold text-emerald-800",
      "Proof complete.",
    )
  } else {
    @html.div(
      class="space-y-2",
      model_targets(game).map(target => {
        let goal_text = match target.requiredKind {
          Some(kind) => entity_text(kind)
          None => "Any term"
        }
        @html.div(
          class="border border-stone-200/80 bg-white/75 px-4 py-3 text-sm text-stone-800 dark:border-stone-800 dark:bg-stone-950/50 dark:text-stone-100",
          goal_text,
        )
      }),
    )
  }
}
