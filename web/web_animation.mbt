///|
const PLAYER_PIECE_ID = "__player__"

///|
const STEP_DURATION = 118.0

///|
const PORTAL_DURATION = 182.0

///|
const MERGE_DURATION = 154.0

///|
priv struct TravelWaypoint {
  at : Double
  pose : ActorPose
}

///|
priv struct ActorMotion {
  id : String
  kind : EntityKind?
  anchorSpace : Int32
  destination : @model.MoveLocation
  destinationFrame : RoomProjection
  hiddenId : String
  start : ActorPose
  end : ActorPose
  waypoint : TravelWaypoint?
  crossing : @model.PortalCrossing?
  startedAt : Double
  duration : Double
}

///|
#cfg(target="js")
extern "js" fn animation_now() -> Double = "() => performance.now()"

///|
fn ActorMotion::progress(self : ActorMotion, timestamp : Double) -> Double {
  elapsed_fraction(timestamp, self.startedAt, self.duration)
}

///|
fn lerp_actor(from : ActorPose, to : ActorPose, t : Double) -> ActorPose {
  {
    x: lerp(from.x, to.x, t),
    y: lerp(from.y, to.y, t),
    size: lerp(from.size, to.size, t),
  }
}

///|
fn ActorMotion::pose(self : ActorMotion, timestamp : Double) -> ActorPose {
  let progress = self.progress(timestamp)
  match self.waypoint {
    Some(waypoint) => {
      let t = ease_in_out(progress)
      if t < waypoint.at {
        lerp_actor(self.start, waypoint.pose, t / waypoint.at)
      } else {
        lerp_actor(
          waypoint.pose,
          self.end,
          (t - waypoint.at) / (1.0 - waypoint.at),
        )
      }
    }
    None => lerp_actor(self.start, self.end, progress * (2.0 - progress))
  }
}

///|
fn displayed_portal_host(
  model : AppModel,
  portal : @model.SpacePortal,
) -> ActorPose {
  for motion in model.actorMotions {
    if motion.id == portal.hostBoxId &&
      motion.anchorSpace == portal.parentSpace &&
      motion.destination.space == portal.parentSpace &&
      motion.crossing is None {
      return motion.pose(model.animationTime)
    }
  }
  cell_pose(portal.hostPosition)
}

///|
fn portal_mouth(crossing : @model.PortalCrossing) -> ActorPose {
  let center = cell_pose(crossing.opening)
  match crossing.side {
    TopSide => { ..center, y: center.y - 0.5, }
    RightSide => { ..center, x: center.x + 0.5, }
    BottomSide => { ..center, y: center.y + 0.5, }
    LeftSide => { ..center, x: center.x - 0.5, }
  }
}

///|
fn has_to_cross_mouth(
  start : ActorPose,
  mouth : ActorPose,
  crossing : @model.PortalCrossing,
) -> Bool {
  let outside = match crossing.side {
    TopSide => start.y < mouth.y
    RightSide => start.x > mouth.x
    BottomSide => start.y > mouth.y
    LeftSide => start.x < mouth.x
  }
  outside == crossing.entering
}

///|
fn orient_travel(
  travel : @model.PieceMove,
  backwards : Bool,
) -> @model.PieceMove {
  if backwards {
    {
      from: travel.to,
      to: travel.from,
      crossing: travel.crossing.map(crossing => {
        ..crossing,
        entering: !crossing.entering,
      }),
    }
  } else {
    travel
  }
}

///|
fn start_actor_motion(
  previous : AppModel,
  game : GameModel,
  id : String,
  kind : EntityKind?,
  travel : @model.PieceMove,
  timestamp : Double,
  merged_into? : String,
  backwards~ : Bool = false,
) -> ActorMotion {
  let existing_index = previous.actorMotions.search_by(actor => {
    actor.id == id && actor.kind == kind && actor.destination == travel.from
  })
  let existing = existing_index.map(index => previous.actorMotions[index])
  let before = match existing {
    Some(actor) =>
      actor.destinationFrame.unproject_actor(actor.pose(previous.animationTime))
    None => {
      let pose = cell_pose(travel.from.pos)
      if merged_into is Some(_) && backwards {
        { ..pose, size: 0.65, }
      } else {
        pose
      }
    }
  }
  let after = cell_pose(travel.to.pos)
  let after = if merged_into is Some(_) && !backwards {
    { ..after, size: 0.6, }
  } else {
    after
  }
  let actor : ActorMotion = {
    id,
    kind,
    anchorSpace: travel.to.space,
    destination: travel.to,
    destinationFrame: room_coordinates,
    hiddenId: if backwards {
      id
    } else {
      merged_into.unwrap_or(id)
    },
    start: before,
    end: after,
    waypoint: None,
    crossing: travel.crossing,
    startedAt: timestamp,
    duration: if merged_into is Some(_) {
      MERGE_DURATION
    } else {
      STEP_DURATION
    },
  }
  match travel.crossing {
    Some(crossing) => {
      guard model_space(game, crossing.portal.childSpace) is Some(child) else {
        return actor
      }
      let host = displayed_portal_host(previous, crossing.portal)
      let child_frame = room_inside_host(host, child.width, child.height)
      let from_frame = if crossing.entering {
        room_coordinates
      } else {
        child_frame
      }
      let to_frame = if crossing.entering {
        child_frame
      } else {
        room_coordinates
      }
      let start = from_frame.project_actor(before)
      let mouth = child_frame.project_actor(portal_mouth(crossing))
      let waypoint = if has_to_cross_mouth(start, mouth, crossing) {
        Some({ at: if crossing.entering { 0.7 } else { 0.3 }, pose: mouth, })
      } else {
        None
      }
      {
        ..actor,
        anchorSpace: crossing.portal.parentSpace,
        destinationFrame: to_frame,
        start,
        end: to_frame.project_actor(after),
        waypoint,
        duration: PORTAL_DURATION,
      }
    }
    None =>
      match existing {
        Some(active) if active.crossing is Some(_) => {
          // Continue in the portal's coordinate system until this actor arrives.
          let waypoint = match active.waypoint {
            Some(waypoint) if ease_in_out(
                active.progress(previous.animationTime),
              ) <
              waypoint.at => Some({ ..waypoint, at: 0.45, })
            _ => None
          }
          {
            ..actor,
            anchorSpace: active.anchorSpace,
            destinationFrame: active.destinationFrame,
            start: active.pose(previous.animationTime),
            end: active.destinationFrame.project_actor(after),
            waypoint,
            crossing: active.crossing,
          }
        }
        _ => actor
      }
  }
}

///|
fn clear_scene_motion(model : AppModel) -> AppModel {
  { ..model, actorMotions: [], cameraMotion: None, }
}

///|
fn sync_scene_motion(
  previous : AppModel,
  next : AppModel,
  timestamp : Double,
) -> AppModel {
  guard previous.viewMode == Play && next.viewMode == Play else {
    return clear_scene_motion(next)
  }
  if physical_equal(previous.gameModel, next.gameModel) &&
    previous.historyIndex == next.historyIndex {
    return next
  }
  let previous_game = display_game(previous)
  let game = display_game(next)
  guard model_level_id(previous_game) == model_level_id(game) else {
    return clear_scene_motion(next)
  }
  let delta = model_move_count(game) - model_move_count(previous_game)
  if delta == 0 {
    if model_player_location(previous_game) == model_player_location(game) &&
      model_boxes(previous_game) == model_boxes(game) {
      return next
    }
    return clear_scene_motion(next)
  }
  guard delta == 1 || delta == -1 else { return clear_scene_motion(next) }
  let backwards = delta < 0
  let trace = model_last_move(if backwards { previous_game } else { game })
  guard trace is Some(trace) else { return clear_scene_motion(next) }
  let travel = orient_travel(trace.player, backwards)
  guard travel.from == model_player_location(previous_game) &&
    travel.to == model_player_location(game) else {
    return clear_scene_motion(next)
  }

  let clocked = { ..next, animationTime: timestamp, }
  let actor_motions = [
    start_actor_motion(previous, game, PLAYER_PIECE_ID, None, travel, timestamp),
  ]
  for box in trace.boxes {
    actor_motions.push(
      start_actor_motion(
        previous,
        game,
        box.id,
        Some(box.kind),
        orient_travel(box.travel, backwards),
        timestamp,
        merged_into?=box.mergedInto,
        backwards~,
      ),
    )
  }
  for actor in previous.actorMotions {
    if actor.progress(timestamp) < 1.0 &&
      !actor_motions.any(next => {
        next.id == actor.id &&
        next.kind == actor.kind &&
        next.anchorSpace == actor.anchorSpace
      }) &&
      !trace.boxes.any(box => {
        box.id == actor.id || box.mergedInto == Some(actor.id)
      }) &&
      actor.kind is Some(_) {
      actor_motions.push(actor)
    }
  }
  let camera_motion = match travel.crossing {
    Some(crossing) =>
      camera_after_crossing(previous, previous_game, game, crossing, timestamp)
    None => next.cameraMotion
  }
  { ..clocked, actorMotions: actor_motions, cameraMotion: camera_motion, }
}

///|
fn step_play_animations(model : AppModel, timestamp : Double) -> AppModel {
  let camera_motion = model.cameraMotion.filter(camera => {
    timestamp - camera.startedAt < CAMERA_DURATION
  })
  let actor_motions = model.actorMotions.filter(actor => {
    actor.progress(timestamp) < 1.0
  })
  {
    ..model,
    animationTime: timestamp,
    cameraMotion: camera_motion,
    actorMotions: actor_motions,
  }
}
