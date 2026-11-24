///|
const ROOM_CELL_SIZE = 48

///|
fn actor_style(
  pose : ActorPose,
  layer : Int32,
  projected_cell : Double,
) -> Array[String] {
  let cell = ROOM_CELL_SIZE.to_double()
  let detail = (90.0 / (projected_cell * pose.size)).min(1.0)
  [
    "width: \{ROOM_CELL_SIZE}px; height: \{ROOM_CELL_SIZE}px;",
    "transform: translate(\{(pose.x - 0.5) * cell}px, \{(pose.y - 0.5) * cell}px) scale(\{pose.size});",
    "z-index: \{layer};",
    "--play-actor-ink: \{lerp(0.18, 1.0, detail)}; --play-actor-glyph: \{detail};",
  ]
}

///|
fn room_actor_view(
  id : String,
  kind : EntityKind?,
  pose : ActorPose,
  projected_cell : Double,
  dispatch : @rabbita.Emit[AppMsg],
  interactive : Bool,
  hovered : Bool,
  animated : Bool,
  child~ : @html.Html? = None,
) -> @html.Html {
  let layer = if kind is Some(SpaceBox(_)) {
    1
  } else if animated || kind is None {
    3
  } else {
    2
  }
  let attrs = @html.Attrs::build().attribute("data-piece", id)
  let body = match kind {
    None =>
      @html.div(class="player-marker", @html.span(class="player-symbol", "λ"))
    Some(kind) => {
      let crate_attrs = @html.Attrs::build()
      if interactive {
        ignore(
          crate_attrs.on_mouseenter(_ => dispatch(SetHoveredBox(Some(id)))),
        )
        ignore(crate_attrs.on_mouseleave(_ => dispatch(SetHoveredBox(None))))
      }
      let classes = crate_class(kind, hovered)
      let classes = if interactive {
        "\{classes} play-room-crate--interactive"
      } else {
        classes
      }
      @html.div(
        class=classes,
        attrs=crate_attrs,
        compact_entity_view(kind, thumbnail=child),
      )
    }
  }
  @html.div(
    class="play-room-actor",
    style=actor_style(pose, layer, projected_cell),
    attrs~,
    body,
  )
}

///|
fn room_opening_marker(
  side : SpaceSide,
  opening : SpaceOpening,
  room : Space,
) -> @html.Html {
  let size = ROOM_CELL_SIZE.to_double()
  let along = (opening.offset.to_double() + 0.18) * size
  let across = (room.width - 1) * ROOM_CELL_SIZE
  let bottom = (room.height - 1) * ROOM_CELL_SIZE
  let style = match side {
    TopSide =>
      ["left: \{along}px; top: 0; width: \{size * 0.64}px; height: 3px;"]
    BottomSide =>
      [
        "left: \{along}px; top: \{bottom + ROOM_CELL_SIZE - 3}px; width: \{size * 0.64}px; height: 3px;",
      ]
    LeftSide =>
      ["left: 0; top: \{along}px; width: 3px; height: \{size * 0.64}px;"]
    RightSide =>
      [
        "left: \{across + ROOM_CELL_SIZE - 3}px; top: \{along}px; width: 3px; height: \{size * 0.64}px;",
      ]
  }
  @html.div(class="play-room-opening", style~, empty_children)
}

///|
fn room_opening_markers(room : Space) -> Array[@html.Html] {
  let markers = []
  let sides : Array[(SpaceSide, SpaceOpening?, Int32)] = [
    (TopSide, room.openings.top, room.width),
    (RightSide, room.openings.right, room.height),
    (BottomSide, room.openings.bottom, room.width),
    (LeftSide, room.openings.left, room.height),
  ]
  for (side, opening, limit) in sides {
    if opening is Some(opening) && opening.offset >= 0 && opening.offset < limit {
      markers.push(room_opening_marker(side, opening, room))
    }
  }
  markers
}
