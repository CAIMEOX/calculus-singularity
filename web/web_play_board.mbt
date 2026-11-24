///|
const PARENT_ROOM_LIMIT = 3

///|
const ROOM_DEPTH_LIMIT = 8

///|
const ROOM_CELL_VISIBILITY = 3.5

///|
const ROOM_TILE_BUDGET = 4500

///|
priv struct PlayScene {
  game : GameModel
  model : AppModel
  dispatch : @rabbita.Emit[AppMsg]
  rooms : Map[Int32, Space]
  remainingTiles : Ref[Int32]
}

///|
fn PlayScene::room(self : PlayScene, id : Int32) -> Space? {
  match self.rooms.get(id) {
    Some(room) => Some(room)
    None => {
      let room = model_space(self.game, id)
      if room is Some(room) {
        self.rooms[id] = room
      }
      room
    }
  }
}

///|
fn room_on_screen(
  scene : PlayScene,
  screen : RoomProjection,
  room : Space,
) -> Bool {
  let viewport = scene.model.boardViewport.unwrap_or(scene.model.viewport)
  let half_width = viewport.width.to_double() / 2.0
  let half_height = viewport.height.to_double() / 2.0
  screen.x < half_width &&
  screen.y < half_height &&
  screen.x + room.width.to_double() * screen.cell > -half_width &&
  screen.y + room.height.to_double() * screen.cell > -half_height
}

///|
fn room_covers_viewport(
  scene : PlayScene,
  screen : RoomProjection,
  room : Space,
) -> Bool {
  let viewport = scene.model.boardViewport.unwrap_or(scene.model.viewport)
  let half_width = viewport.width.to_double() / 2.0
  let half_height = viewport.height.to_double() / 2.0
  screen.x <= -half_width &&
  screen.y <= -half_height &&
  screen.x + room.width.to_double() * screen.cell >= half_width &&
  screen.y + room.height.to_double() * screen.cell >= half_height
}

///|
fn place_room(
  content : @html.Html,
  relative : RoomProjection,
  parent_cell : Double,
) -> @html.Html {
  let scale = relative.cell * parent_cell / ROOM_CELL_SIZE.to_double()
  @html.div(
    class="play-room-placement",
    style=[
      "transform: translate(\{relative.x * parent_cell}px, \{relative.y * parent_cell}px) scale(\{scale});",
    ],
    content,
  )
}

///|
fn projected_child_room(
  scene : PlayScene,
  parent_screen : RoomProjection,
  host : ActorPose,
  child_id : Int32,
  depth : Int32,
  focus_path : @list.List[String]?,
) -> @html.Html? {
  guard scene.room(child_id) is Some(room) else { return None }
  let screen = parent_screen.project_room(
    room_inside_host(host, room.width, room.height),
  )
  guard room_on_screen(scene, screen, room) else { return Some(@html.nothing) }
  let focused_branch = focus_path is Some(_)
  if !focused_branch &&
    (
      screen.cell < ROOM_CELL_VISIBILITY ||
      depth >= ROOM_DEPTH_LIMIT ||
      scene.remainingTiles.val < room.width * room.height
    ) {
    Some(@html.div(class="play-room-distant", empty_children))
  } else {
    let host_frame = room_inside_host(
      { x: 0.5, y: 0.5, size: 1.0, },
      room.width,
      room.height,
    )
    Some(
      place_room(
        projected_room_view(scene, child_id, room, screen, depth, focus_path),
        host_frame,
        ROOM_CELL_SIZE.to_double(),
      ),
    )
  }
}

///|
fn child_focus_path(
  path : @list.List[String]?,
  host_id : String,
) -> @list.List[String]? {
  match path {
    Some(More(focused_host, tail~)) if focused_host == host_id => Some(tail)
    _ => None
  }
}

///|
fn projected_room_actor(
  scene : PlayScene,
  screen : RoomProjection,
  depth : Int32,
  focus_path : @list.List[String]?,
  id : String,
  kind : EntityKind?,
  pose : ActorPose,
  animated : Bool,
) -> @html.Html {
  let child = match kind {
    Some(SpaceBox(child_id)) =>
      projected_child_room(
        scene,
        screen,
        pose,
        child_id,
        depth + 1,
        child_focus_path(focus_path, id),
      )
    _ => None
  }
  let focused = focus_path is Some(Empty)
  let hovered = focused && scene.model.hoveredBoxId == Some(id)
  room_actor_view(
    id,
    kind,
    pose,
    screen.cell,
    scene.dispatch,
    focused,
    hovered,
    animated,
    child~,
  )
}

///|
fn projected_room_view(
  scene : PlayScene,
  space_id : Int32,
  room : Space,
  screen : RoomProjection,
  depth : Int32,
  focus_path : @list.List[String]?,
) -> @html.Html {
  scene.remainingTiles.val -= room.width * room.height
  let motions = scene.model.actorMotions
  let actors : Map[String, @html.Html] = Map([])
  for box in room.boxes {
    if !is_wall_kind(box.kind) &&
      !motions.any(actor => {
        actor.kind is Some(_) &&
        actor.destination.space == space_id &&
        actor.hiddenId == box.id
      }) {
      actors["box:\{box.id}"] = projected_room_actor(
        scene,
        screen,
        depth,
        focus_path,
        box.id,
        Some(box.kind),
        cell_pose(box.position),
        false,
      )
    }
  }
  if space_id == model_player_space(scene.game) &&
    !motions.any(actor => actor.kind is None) {
    actors["player"] = projected_room_actor(
      scene,
      screen,
      depth,
      focus_path,
      PLAYER_PIECE_ID,
      None,
      cell_pose(model_player(scene.game)),
      false,
    )
  }
  for index, actor in motions {
    if actor.anchorSpace == space_id {
      let pose = actor.pose(scene.model.animationTime)
      let key = if actor.kind is None {
        "player"
      } else if actor.hiddenId == actor.id {
        "box:\{actor.id}"
      } else {
        "merging:\{index}"
      }
      actors[key] = projected_room_actor(
        scene,
        screen,
        depth,
        focus_path,
        actor.id,
        actor.kind,
        pose,
        true,
      )
    }
  }
  let attrs = @html.Attrs::build().attribute("data-room", "\{space_id}")
  if focus_path is Some(Empty) {
    ignore(attrs.attribute("data-room-focused", "true"))
  }
  @html.div(
    class=if screen.cell < 11.0 {
      "play-room play-room--small"
    } else {
      "play-room"
    },
    attrs~,
    board_grid_shell_with_size(
      room.width,
      room.height,
      board_surface_view(room),
      overlay=Some(
        @html.div(class="absolute inset-0", [
          @html.div(class="absolute inset-0", room_opening_markers(room)),
          @html.div(class="absolute inset-0", actors),
        ]),
      ),
      fit=Some({
        width: room.width * ROOM_CELL_SIZE,
        height: room.height * ROOM_CELL_SIZE,
      }),
      frameless=true,
    ),
  )
}

///|
fn play_board_scene_view(
  dispatch : @rabbita.Emit[AppMsg],
  model : AppModel,
  play : PlayViewData,
) -> @html.Html {
  let game = play.displayModel
  let scene : PlayScene = {
    game,
    model,
    dispatch,
    rooms: Map([]),
    remainingTiles: Ref(ROOM_TILE_BUDGET),
  }
  let parents = @model.model_view_parent_portals(game, PARENT_ROOM_LIMIT)
  let mut projection = current_camera(
    model,
    game,
    play.layout.boardFit,
    !parents.is_empty(),
  )
  let mut root_space = model_player_space(game)
  let mut path : @list.List[String] = List([])
  for portal in parents {
    guard scene.room(root_space) is Some(child) else { break }
    if room_covers_viewport(scene, projection, child) {
      break
    }
    let host = displayed_portal_host(model, portal)
    projection = projection.parent_room(
      room_inside_host(host, child.width, child.height),
    )
    root_space = portal.parentSpace
    path = @list.cons(portal.hostBoxId, path)
  }
  let world = match scene.room(root_space) {
    Some(room) =>
      place_room(
        projected_room_view(scene, root_space, room, projection, 0, Some(path)),
        projection,
        1.0,
      )
    None => @html.nothing
  }
  @html.div(
    class="play-world \{board_viewport_class(play.layout.mode)}",
    @html.div(class="play-world-origin", world),
  )
}
