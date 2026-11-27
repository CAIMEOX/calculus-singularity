///|
const PARENT_ROOM_LIMIT = 3

///|
const ROOM_DEPTH_LIMIT = 8

///|
const ROOM_CELL_VISIBILITY = 3.5

///|
const ROOM_TILE_BUDGET = 4500

///|
priv struct RoomRenderData {
  space : Space
  lookup : BoardLookup
  memoKey : Int32
  parameterBoxId : String?
}

///|
fn RoomRenderData::matches_goal(
  self : RoomRenderData,
  position : Position,
  kind : EntityKind,
) -> Bool {
  find_target_at(self.space.width, self.space.targets, self.lookup, position)
  is Some(target) &&
  target.accepts(kind)
}

///|
priv struct PlaySceneContent {
  liveGame : GameModel
  historyIndex : Int32?
  game : GameModel
  parents : Array[@model.SpacePortal]
  rooms : Map[Int32, RoomRenderData]
}

///|
priv struct PlayRenderCache {
  mut content : PlaySceneContent?
  mut nextMemoKey : Int32
}

///|
fn PlayRenderCache::scene(
  self : PlayRenderCache,
  model : AppModel,
) -> PlaySceneContent {
  if self.content is Some(content) &&
    physical_equal(content.liveGame, model.gameModel) &&
    content.historyIndex == model.historyIndex {
    return content
  }
  let game = display_game(model)
  let content : PlaySceneContent = {
    liveGame: model.gameModel,
    historyIndex: model.historyIndex,
    game,
    parents: @model.model_view_parent_portals(game, PARENT_ROOM_LIMIT),
    rooms: Map([]),
  }
  self.content = Some(content)
  content
}

///|
priv struct PlayScene {
  content : PlaySceneContent
  cache : PlayRenderCache
  model : AppModel
  dispatch : @rabbita.Emit[AppMsg]
  actorReferenceCell : Double
  remainingTiles : Ref[Int32]
}

///|
fn PlayScene::room(self : PlayScene, id : Int32) -> RoomRenderData? {
  if self.content.rooms.get(id) is Some(room) {
    return Some(room)
  }
  guard model_space(self.content.game, id) is Some(space) else { return None }
  let lookup = build_board_lookup(
    space.width,
    space.height,
    space.boxes,
    space.targets,
  )
  let room : RoomRenderData = {
    space,
    lookup,
    memoKey: self.cache.nextMemoKey,
    parameterBoxId: @model.model_parameter_box(self.content.game, id),
  }
  // Passive surface, interactive surface, openings, light miniature and dark miniature.
  self.cache.nextMemoKey += 5
  self.content.rooms[id] = room
  Some(room)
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
  guard scene.room(child_id) is Some(data) else { return None }
  let room = data.space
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
    let dark = scene.model.darkMode
    let key = data.memoKey + (if dark { 4 } else { 3 })
    Some(
      @html.memo_by(room, room => distant_room_view(room, dark), by=_ => key),
    )
  } else {
    let host_frame = room_inside_host(
      { x: 0.5, y: 0.5, size: 1.0, },
      room.width,
      room.height,
    )
    Some(
      place_room(
        projected_room_view(scene, child_id, data, screen, depth, focus_path),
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
  goal_emphasis~ : Double = 0.0,
  parameter~ : Bool = false,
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
  let hovered = focused &&
    current_board_inspection(scene.model) == Some(InspectCrate(id))
  // Keep full color at the active room's resting tile size.
  let detail = (scene.actorReferenceCell / (screen.cell * pose.size)).min(1.0)
  let ink = lerp(0.14, 1.0, detail * detail)
  room_actor_view(
    id,
    kind,
    pose,
    lerp(ink, 1.0, goal_emphasis),
    scene.dispatch,
    focused,
    hovered,
    animated,
    dark=scene.model.darkMode,
    child~,
    parameter~,
  )
}

///|
fn projected_room_view(
  scene : PlayScene,
  space_id : Int32,
  data : RoomRenderData,
  screen : RoomProjection,
  depth : Int32,
  focus_path : @list.List[String]?,
) -> @html.Html {
  let room = data.space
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
        parameter=data.parameterBoxId == Some(box.id),
        goal_emphasis=if data.matches_goal(box.position, box.kind) {
          1.0
        } else {
          0.0
        },
      )
    }
  }
  if space_id == model_player_space(scene.content.game) &&
    !motions.any(actor => actor.kind is None) {
    actors["player"] = projected_room_actor(
      scene,
      screen,
      depth,
      focus_path,
      PLAYER_PIECE_ID,
      None,
      cell_pose(model_player(scene.content.game)),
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
      let goal_emphasis = if actor.kind is Some(kind) &&
        actor.hiddenId == actor.id &&
        scene.room(actor.destination.space) is Some(destination) &&
        destination.matches_goal(actor.destination.pos, kind) {
        ease_in_out(actor.progress(scene.model.animationTime))
      } else {
        0.0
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
        goal_emphasis~,
        parameter=data.parameterBoxId == Some(actor.id),
      )
    }
  }
  let attrs = @html.Attrs::build().attribute("data-room", "\{space_id}")
  let focused = focus_path is Some(Empty)
  if focused {
    ignore(attrs.attribute("data-room-focused", "true"))
  }
  let viewport = scene.model.boardViewport.unwrap_or(scene.model.viewport)
  let room_extent = screen.cell *
    @cmp.maximum(room.width, room.height).to_double()
  let detail = (@cmp.maximum(viewport.width, viewport.height).to_double() /
  room_extent).min(1.0)
  let surface_key = data.memoKey + (if focused { 1 } else { 0 })
  let surface = @html.memo_by(
    room,
    room => board_surface_view(room, data.lookup, scene.dispatch, focused),
    by=_ => surface_key,
  )
  let openings = @html.memo_by(
    room,
    room => @html.div(class="absolute inset-0", room_opening_markers(room)),
    by=_ => data.memoKey + 2,
  )
  @html.div(
    class="play-room",
    style=["--play-terrain-contrast: \{lerp(38.0, 100.0, detail)}%;"],
    attrs~,
    board_grid_shell_with_size(
      room.width,
      room.height,
      surface,
      overlay=Some(
        @html.div(class="absolute inset-0", [
          openings,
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
  cache : PlayRenderCache,
  content : PlaySceneContent,
) -> @html.Html {
  let game = content.game
  let parents = content.parents
  let resting = resting_camera(game, play.boardFit, !parents.is_empty())
  let scene : PlayScene = {
    content,
    cache,
    model,
    dispatch,
    actorReferenceCell: actor_reference_cell(model, resting.cell),
    remainingTiles: Ref(ROOM_TILE_BUDGET),
  }
  let mut projection = current_camera(model, resting)
  let mut root_space = model_player_space(game)
  let mut path : @list.List[String] = List([])
  for portal in parents {
    guard scene.room(root_space) is Some({ space: child, .. }) else { break }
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
  @html.div(class="play-world", @html.div(class="play-world-origin", world))
}
