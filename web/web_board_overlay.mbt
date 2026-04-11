///|
fn board_entity_translate(piece : BoardRenderPiece) -> String {
  "transform: translate(\{piece.translateX}%, \{piece.translateY}%);"
}

///|
fn board_entity_scale(piece : BoardRenderPiece) -> String {
  "transform: scale(\{piece.scaleX}, \{piece.scaleY});"
}

///|
fn board_ghost_transform(ghost : BoardRenderGhost) -> String {
  "transform: translate(\{ghost.translateX}%, \{ghost.translateY}%) scale(\{ghost.scaleX}, \{ghost.scaleY}); opacity: \{ghost.opacity};"
}

///|
fn board_entity_slot_style(piece : BoardRenderPiece) -> Array[String] {
  let z_index = if piece.isPlayer { 3 } else if piece.hovered { 2 } else { 1 }
  [
    "grid-column: \{piece.x + 1};",
    "grid-row: \{piece.y + 1};",
    "z-index: \{z_index};",
  ]
}

///|
fn board_ghost_slot_style(ghost : BoardRenderGhost) -> Array[String] {
  ["grid-column: \{ghost.x + 1};", "grid-row: \{ghost.y + 1};", "z-index: 2;"]
}

///|
fn board_entity_view(
  piece : BoardRenderPiece,
  dispatch : @rabbita.Dispatch[AppMsg],
  thumbnail? : @html.Html? = None,
) -> @html.Html {
  let translate_style = [board_entity_translate(piece)]
  let scale_style = [board_entity_scale(piece)]
  if piece.isPlayer {
    @html.div(
      class="board-entity-slot board-entity-slot--player",
      style=board_entity_slot_style(piece),
      [
        @html.div(
          class="board-entity-anchor board-entity-motion",
          style=translate_style,
          [
            @html.div(
              class="player-marker board-entity-scale",
              style=scale_style,
              @html.span(class="player-symbol", "λ"),
            ),
          ],
        ),
      ],
    )
  } else {
    let kind = match piece.kind {
      Some(kind) => kind
      None => Wall
    }
    let attrs = @html.Attrs::build()
      .on_mouseenter(_ => dispatch(SetHoveredBox(Some(piece.id))))
      .on_mouseleave(_ => dispatch(SetHoveredBox(None)))
    @html.div(class="board-entity-slot", style=board_entity_slot_style(piece), [
      @html.div(
        class="board-entity-anchor board-entity-motion",
        style=translate_style,
        [
          @html.div(
            class="\{crate_class(kind, piece.hovered)} board-entity-scale",
            style=scale_style,
            attrs~,
            compact_entity_view(kind, thumbnail~),
          ),
        ],
      ),
    ])
  }
}

///|
fn board_ghost_view(ghost : BoardRenderGhost) -> @html.Html {
  @html.div(
    class="board-entity-slot board-entity-slot--ghost",
    style=board_ghost_slot_style(ghost),
    [
      @html.div(
        class="\{crate_class(ghost.kind, false)} board-entity-motion board-merge-ghost",
        style=[board_ghost_transform(ghost)],
        entity_badge(ghost.kind, compact=true),
      ),
    ],
  )
}

///|
fn board_entity_layer(
  game : GameModel,
  hovered_box_id : String?,
  dispatch : @rabbita.Dispatch[AppMsg],
  motion : BoardMotion?,
  width : Int,
  height : Int,
  show_player? : Bool = true,
) -> @html.Html {
  let pieces : Map[String, @html.Html] = {}
  for piece in board_render_pieces(game, hovered_box_id, motion, show_player~) {
    let thumbnail = match piece.kind {
      Some(SpaceBox(index)) => model_space_thumbnail_view(game, index, 1)
      _ => None
    }
    pieces[piece.id] = board_entity_view(piece, dispatch, thumbnail~)
  }
  for ghost in merge_ghosts(motion) {
    pieces[ghost.id] = board_ghost_view(ghost)
  }
  for ghost in transfer_ghosts(motion) {
    pieces[ghost.id] = board_ghost_view(ghost)
  }
  @html.div(
    class="board-overlay-grid absolute inset-0 grid gap-px",
    style=[
      "grid-template-columns: repeat(\{width}, minmax(0, 1fr));",
      "grid-template-rows: repeat(\{height}, minmax(0, 1fr));",
    ],
    pieces,
  )
}

///|
fn board_overlay_view(
  game : GameModel,
  hovered_box_id : String?,
  dispatch : @rabbita.Dispatch[AppMsg],
  motion : BoardMotion?,
  show_player? : Bool = true,
) -> @html.Html {
  board_entity_layer(
    game,
    hovered_box_id,
    dispatch,
    motion,
    model_width(game),
    model_height(game),
    show_player~,
  )
}
