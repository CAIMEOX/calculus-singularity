///|
priv struct SpaceThumbnail {
  width : Int32
  height : Int32
  boxes : Array[Box]
  targets : Array[Target]
  player : Position?
}

///|
fn level_space_thumbnail(level : Level, space_id : Int32) -> SpaceThumbnail? {
  if space_id >= 0 && space_id < level.spaces.length() {
    let space = level.spaces[space_id]
    Some({
      width: space.width,
      height: space.height,
      boxes: space.boxes,
      targets: space.targets,
      player: if level.playerStartLoc.space == space_id {
        Some(level.playerStartLoc.pos)
      } else {
        None
      },
    })
  } else {
    None
  }
}

///|
fn model_space_thumbnail(game : GameModel, space_id : Int32) -> SpaceThumbnail? {
  match model_space(game, space_id) {
    Some(space) =>
      Some({
        width: space.width,
        height: space.height,
        boxes: space.boxes,
        targets: space.targets,
        player: model_space_player(game, space_id),
      })
    None => None
  }
}

///|
fn level_space_thumbnail_view(
  level : Level,
  space_id : Int32,
  depth : Int32,
) -> @html.Html? {
  match level_space_thumbnail(level, space_id) {
    Some(thumbnail) => {
      let nested_views : Map[Int32, @html.Html] = Map([])
      if depth > 0 {
        for box in thumbnail.boxes {
          match box.kind {
            SpaceBox(child_space) =>
              if nested_views.get(child_space) is None {
                let child_depth = if child_space == space_id {
                  0
                } else {
                  depth - 1
                }
                match
                  level_space_thumbnail_view(level, child_space, child_depth) {
                  Some(view) => nested_views[child_space] = view
                  None => ()
                }
              }
            _ => ()
          }
        }
      }
      Some(render_space_thumbnail(space_id, thumbnail, nested_views~))
    }
    None => None
  }
}

///|
fn model_space_thumbnail_view(
  game : GameModel,
  space_id : Int32,
  depth : Int32,
) -> @html.Html? {
  match model_space_thumbnail(game, space_id) {
    Some(thumbnail) => {
      let nested_views : Map[Int32, @html.Html] = Map([])
      if depth > 0 {
        for box in thumbnail.boxes {
          match box.kind {
            SpaceBox(child_space) =>
              if nested_views.get(child_space) is None {
                let child_depth = if child_space == space_id {
                  0
                } else {
                  depth - 1
                }
                match
                  model_space_thumbnail_view(game, child_space, child_depth) {
                  Some(view) => nested_views[child_space] = view
                  None => ()
                }
              }
            _ => ()
          }
        }
      }
      Some(render_space_thumbnail(space_id, thumbnail, nested_views~))
    }
    None => None
  }
}

///|
fn entity_badge(kind : EntityKind, compact~ : Bool = false) -> @html.Html {
  if compact {
    @html.span(class=entity_symbol_class(kind), entity_symbol(kind))
  } else {
    @html.span(class=entity_pill_class(kind), entity_text(kind))
  }
}

///|
fn entity_symbol(kind : EntityKind) -> String {
  match kind {
    Wall => ""
    Term(Atom(name)) => name
    Term(Implication(_, _)) => "→"
    Term(And(_, _)) => "∧"
    Term(Or(_, _)) => "∨"
    Term(Neg(_)) => "¬"
    Token(Pi1) => "π₁"
    Token(Pi2) => "π₂"
    SpaceBox(index) => if index < 10 { "\{index}" } else { "S\{index}" }
  }
}

///|
fn formula_precedence(formula : Formula) -> Int32 {
  match formula {
    Implication(_, _) => 10
    Or(_, _) => 20
    And(_, _) => 30
    Neg(_) => 40
    _ => 50
  }
}

///|
fn maybe_wrap(text : String, formula : Formula, outer_prec : Int32) -> String {
  if formula_precedence(formula) < outer_prec {
    "(\{text})"
  } else {
    text
  }
}

///|
fn formula_text_prec(formula : Formula, outer_prec : Int32) -> String {
  match formula {
    Atom(name) => name
    Neg(inner) =>
      maybe_wrap("¬\{formula_text_prec(inner, 41)}", formula, outer_prec)
    Or(left, right) =>
      maybe_wrap(
        "\{formula_text_prec(left, 21)} ∨ \{formula_text_prec(right, 21)}",
        formula,
        outer_prec,
      )
    And(left, right) =>
      maybe_wrap(
        "\{formula_text_prec(left, 31)} ∧ \{formula_text_prec(right, 31)}",
        formula,
        outer_prec,
      )
    Implication(left, right) =>
      maybe_wrap(
        "\{formula_text_prec(left, 11)} → \{formula_text_prec(right, 11)}",
        formula,
        outer_prec,
      )
  }
}

///|
fn entity_text(kind : EntityKind) -> String {
  match kind {
    Wall => "Wall"
    Term(formula) => formula_text_prec(formula, 0)
    Token(Pi1) => "π₁"
    Token(Pi2) => "π₂"
    SpaceBox(index) => "Space \{index}"
  }
}

///|
fn entity_symbol_class(kind : EntityKind) -> String {
  let size_class = match kind {
    Term(Atom(name)) if name.length() > 1 => "board-kind-symbol--wide"
    Token(Pi1) | Token(Pi2) => "board-kind-symbol--wide"
    SpaceBox(index) if index >= 10 => "board-kind-symbol--wide"
    _ => "board-kind-symbol--single"
  }
  let tone_class = match kind {
    Wall => "board-kind-symbol--wall"
    Term(Atom(_)) => "board-kind-symbol--atom"
    Term(Implication(_, _)) => "board-kind-symbol--implication"
    Term(And(_, _)) => "board-kind-symbol--and"
    Term(Or(_, _)) => "board-kind-symbol--or"
    Term(Neg(_)) => "board-kind-symbol--neg"
    Token(Pi1) => "board-kind-symbol--pi1"
    Token(Pi2) => "board-kind-symbol--pi2"
    SpaceBox(_) => "board-kind-symbol--space"
  }
  "board-kind-symbol \{size_class} \{tone_class}"
}

///|
fn entity_pill_class(kind : EntityKind) -> String {
  let tone_class = match kind {
    Wall => "logic-kind-pill--wall"
    Term(Atom(_)) => "logic-kind-pill--atom"
    Term(Implication(_, _)) => "logic-kind-pill--implication"
    Term(And(_, _)) => "logic-kind-pill--and"
    Term(Or(_, _)) => "logic-kind-pill--or"
    Term(Neg(_)) => "logic-kind-pill--neg"
    Token(Pi1) => "logic-kind-pill--pi1"
    Token(Pi2) => "logic-kind-pill--pi2"
    SpaceBox(_) => "logic-kind-pill--space"
  }
  "logic-kind-pill \{tone_class}"
}

///|
fn space_thumb_cell_class(
  boxes : Array[Box],
  targets : Array[Target],
  pos : Position,
) -> String {
  let has_target = targets.search_by(target => target.position == pos)
    is Some(_)
  let box = boxes.search_by(box => box.position == pos)
  let floor_class = if has_target {
    "space-thumb-cell space-thumb-cell--target"
  } else {
    "space-thumb-cell space-thumb-cell--floor"
  }
  match box {
    Some(index) =>
      match boxes[index].kind {
        Wall => "\{floor_class} space-thumb-cell--wall"
        SpaceBox(_) => "\{floor_class} space-thumb-cell--nested"
        _ => "\{floor_class} space-thumb-cell--box"
      }
    None => floor_class
  }
}

///|
fn render_space_thumbnail(
  index : Int32,
  thumbnail : SpaceThumbnail,
  nested_views~ : Map[Int32, @html.Html] = Map([]),
) -> @html.Html {
  let lookup = build_board_lookup(
    thumbnail.width,
    thumbnail.height,
    thumbnail.boxes,
    thumbnail.targets,
  )
  let cells : Array[@html.Html] = []
  for y in 0..<thumbnail.height {
    for x in 0..<thumbnail.width {
      let pos : Position = { x, y, }
      let target = find_target_at(
        thumbnail.width,
        thumbnail.targets,
        lookup,
        pos,
      )
      let box = find_box_at(thumbnail.width, thumbnail.boxes, lookup, pos)
      let cell_children : Array[@html.Html] = []
      match target {
        Some(_) =>
          cell_children.push(
            @html.div(
              class="space-thumb-target-glow pointer-events-none",
              empty_children,
            ),
          )
        None => ()
      }
      match box {
        Some(b) =>
          match b.kind {
            Wall => ()
            SpaceBox(child_space) =>
              match nested_views.get(child_space) {
                Some(view) => cell_children.push(view)
                None =>
                  cell_children.push(
                    @html.div(class=space_thumb_piece_class(b.kind), [
                      @html.span(
                        class="space-thumb-symbol",
                        entity_symbol(b.kind),
                      ),
                    ]),
                  )
              }
            kind =>
              cell_children.push(
                @html.div(class=space_thumb_piece_class(kind), [
                  @html.span(class="space-thumb-symbol", entity_symbol(kind)),
                ]),
              )
          }
        None => ()
      }
      match thumbnail.player {
        Some(player_pos) if player_pos == pos =>
          cell_children.push(
            @html.div(class="space-thumb-piece space-thumb-piece--player", [
              @html.span(class="space-thumb-player-symbol", "λ"),
            ]),
          )
        _ => ()
      }
      cells.push(
        @html.div(
          class=space_thumb_cell_class(thumbnail.boxes, thumbnail.targets, pos),
          cell_children,
        ),
      )
    }
  }
  let _ = index
  @html.div(
    class="space-thumb-grid",
    style=[
      "grid-template-columns: repeat(\{thumbnail.width}, minmax(0, 1fr));",
      "grid-template-rows: repeat(\{thumbnail.height}, minmax(0, 1fr));",
    ],
    cells,
  )
}

///|
fn compact_entity_view(
  kind : EntityKind,
  thumbnail~ : @html.Html? = None,
) -> @html.Html {
  match (kind, thumbnail) {
    (SpaceBox(_), Some(space_thumb)) => space_thumb
    _ => entity_badge(kind, compact=true)
  }
}

///|
fn entity_tone_class(kind : EntityKind) -> String {
  match kind {
    Term(Atom(_)) => "board-crate--atom"
    Term(Implication(_, _)) => "board-crate--implication"
    Term(And(_, _)) => "board-crate--and"
    Term(Or(_, _)) => "board-crate--or"
    Term(Neg(_)) => "board-crate--neg"
    Token(Pi1) => "board-crate--pi1"
    Token(Pi2) => "board-crate--pi2"
    SpaceBox(_) => "board-crate--space"
    Wall => "board-crate--wall"
  }
}

///|
fn crate_class(kind : EntityKind, hovered : Bool) -> String {
  let tone_class = entity_tone_class(kind)
  if hovered {
    "board-crate \{tone_class} board-crate--hover"
  } else {
    "board-crate \{tone_class}"
  }
}

///|
fn space_thumb_piece_class(kind : EntityKind) -> String {
  "space-thumb-piece \{entity_tone_class(kind)}"
}

///|
fn is_wall_kind(kind : EntityKind) -> Bool {
  match kind {
    Wall => true
    _ => false
  }
}
