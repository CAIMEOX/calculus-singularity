///|
const CAMERA_DURATION = 235.0

///|
priv struct RoomProjection {
  x : Double
  y : Double
  cell : Double
}

///|
priv struct ActorPose {
  x : Double
  y : Double
  size : Double
}

///|
priv struct CameraMotion {
  from : RoomProjection
  fromActorCell : Double
  startedAt : Double
}

///|
let room_coordinates : RoomProjection = { x: 0.0, y: 0.0, cell: 1.0, }

///|
fn cell_pose(position : Position) -> ActorPose {
  {
    x: position.x.to_double() + 0.5,
    y: position.y.to_double() + 0.5,
    size: 1.0,
  }
}

///|
fn room_inside_host(
  host : ActorPose,
  width : Int32,
  height : Int32,
) -> RoomProjection {
  let cell = host.size / @cmp.maximum(width, height).to_double()
  {
    x: host.x - width.to_double() * cell / 2.0,
    y: host.y - height.to_double() * cell / 2.0,
    cell,
  }
}

///|
fn RoomProjection::project_room(
  self : RoomProjection,
  relative : RoomProjection,
) -> RoomProjection {
  {
    x: self.x + relative.x * self.cell,
    y: self.y + relative.y * self.cell,
    cell: self.cell * relative.cell,
  }
}

///|
fn RoomProjection::parent_room(
  child : RoomProjection,
  relative : RoomProjection,
) -> RoomProjection {
  let cell = child.cell / relative.cell
  { x: child.x - relative.x * cell, y: child.y - relative.y * cell, cell, }
}

///|
fn RoomProjection::project_actor(
  self : RoomProjection,
  actor : ActorPose,
) -> ActorPose {
  {
    x: self.x + actor.x * self.cell,
    y: self.y + actor.y * self.cell,
    size: actor.size * self.cell,
  }
}

///|
fn RoomProjection::unproject_actor(
  self : RoomProjection,
  actor : ActorPose,
) -> ActorPose {
  {
    x: (actor.x - self.x) / self.cell,
    y: (actor.y - self.y) / self.cell,
    size: actor.size / self.cell,
  }
}

///|
fn lerp(from : Double, to : Double, t : Double) -> Double {
  from + (to - from) * t
}

///|
fn ease_in_out(t : Double) -> Double {
  t * t * (3.0 - 2.0 * t)
}

///|
fn elapsed_fraction(
  timestamp : Double,
  start : Double,
  duration : Double,
) -> Double {
  ((timestamp - start) / duration).max(0.0).min(1.0)
}

///|
fn interpolate_camera(
  from : RoomProjection,
  to : RoomProjection,
  progress : Double,
) -> RoomProjection {
  let t = ease_in_out(progress)
  let cell = from.cell * @math.pow(to.cell / from.cell, t)
  // Interpolate the point under the center of the viewport in room coordinates.
  {
    x: lerp(from.x / from.cell, to.x / to.cell, t) * cell,
    y: lerp(from.y / from.cell, to.y / to.cell, t) * cell,
    cell,
  }
}

///|
fn resting_camera(
  game : GameModel,
  fit : BoardFit,
  has_parent : Bool,
) -> RoomProjection {
  let width = model_width(game).to_double()
  let height = model_height(game).to_double()
  let inset = if has_parent { 0.82 } else { 1.0 }
  let cell = (fit.width.to_double() / width).min(
      fit.height.to_double() / height,
    ) *
    inset
  { x: -width * cell / 2.0, y: -height * cell / 2.0, cell, }
}

///|
fn current_camera(model : AppModel, target : RoomProjection) -> RoomProjection {
  match model.cameraMotion {
    Some(camera) =>
      interpolate_camera(
        camera.from,
        target,
        elapsed_fraction(model.animationTime, camera.startedAt, CAMERA_DURATION),
      )
    None => target
  }
}

///|
fn actor_reference_cell(model : AppModel, resting_cell : Double) -> Double {
  match model.cameraMotion {
    Some(camera) => {
      let progress = elapsed_fraction(
        model.animationTime,
        camera.startedAt,
        CAMERA_DURATION,
      )
      lerp(camera.fromActorCell, resting_cell, ease_in_out(progress))
    }
    None => resting_cell
  }
}

///|
fn camera_after_crossing(
  previous : AppModel,
  previous_game : GameModel,
  next_game : GameModel,
  crossing : @model.PortalCrossing,
  timestamp : Double,
) -> CameraMotion? {
  guard model_space(next_game, crossing.portal.childSpace) is Some(child) else {
    return None
  }
  let previous_rest = resting_camera(
    previous_game,
    fit_play_board(previous, previous_game),
    @model.model_view_parent_portals(previous_game, 1).length() > 0,
  )
  let from = current_camera(previous, previous_rest)
  let host = displayed_portal_host(previous, crossing.portal)
  let child_local = room_inside_host(host, child.width, child.height)
  Some({
    from: if crossing.entering {
      from.project_room(child_local)
    } else {
      from.parent_room(child_local)
    },
    fromActorCell: actor_reference_cell(previous, previous_rest.cell),
    startedAt: timestamp,
  })
}
