///|
const ROOM_CELL_SIZE = 48

///|
fn actor_style(
  pose : ActorPose,
  layer : Int32,
  opacity : Double,
) -> Array[String] {
  let cell = ROOM_CELL_SIZE.to_double()
  [
    "width: \{ROOM_CELL_SIZE}px; height: \{ROOM_CELL_SIZE}px;",
    "transform: translate(\{(pose.x - 0.5) * cell}px, \{(pose.y - 0.5) * cell}px) scale(\{pose.size});",
    "z-index: \{layer};",
    "--play-actor-ink: \{opacity};",
  ]
}

///|
fn room_actor_view(
  id : String,
  kind : EntityKind?,
  pose : ActorPose,
  opacity : Double,
  dispatch : @rabbita.Emit[AppMsg],
  interactive : Bool,
  hovered : Bool,
  animated : Bool,
  dark~ : Bool,
  child~ : @html.Html? = None,
  parameter~ : Bool = false,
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
    None => @html.div(class="player-marker", player_texture_view(dark))
    Some(kind) if interactive => {
      let inspection = InspectCrate(id)
      let classes = crate_class(kind, hovered)
      let label = if parameter {
        "Parameter x · \{entity_text(kind)}"
      } else {
        entity_text(kind)
      }
      @html.button(
        class="\{classes} play-room-crate--interactive",
        type_="button",
        attrs=play_inspection_attrs(dispatch, inspection, label),
        on_click=dispatch(ToggleBoardPin(inspection)),
        compact_entity_view(kind, dark, thumbnail=child, parameter~),
      )
    }
    Some(kind) =>
      @html.div(
        class=crate_class(kind, false),
        compact_entity_view(kind, dark, thumbnail=child, parameter~),
      )
  }
  @html.div(
    class="play-room-actor",
    style=actor_style(pose, layer, opacity),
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
