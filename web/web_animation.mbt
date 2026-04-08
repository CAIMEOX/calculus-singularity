///|
const PLAYER_PIECE_ID = "__player__"

///|
const SPRING_STIFFNESS = 168.0

///|
const SPRING_DAMPING = 24.0

///|
const MAX_FRAME_DT = 0.04

///|
const SNAP_DISTANCE = 0.002

///|
const SNAP_SPEED = 0.03

///|
const MERGE_DURATION = 0.22

///|
const MERGE_PI = 3.141592653589793

///|
priv struct MotionPiece {
  x : Double
  y : Double
  vx : Double
  vy : Double
}

///|
priv struct BoardMotion {
  lastUpdatedMs : Double
  pieces : Map[String, MotionPiece]
  merges : Array[MergeEffect]
}

///|
priv struct AxisMotion {
  pos : Double
  vel : Double
}

///|
priv struct BoardTarget {
  id : String
  x : Int
  y : Int
  kind : EntityKind?
  isPlayer : Bool
}

///|
priv struct MergeSource {
  id : String
  kind : EntityKind
  x : Int
  y : Int
}

///|
priv struct MergeEffect {
  targetId : String
  targetX : Int
  targetY : Int
  progress : Double
  sourceA : MergeSource
  sourceB : MergeSource
}

///|
priv struct BoardRenderPiece {
  id : String
  x : Int
  y : Int
  kind : EntityKind?
  isPlayer : Bool
  hovered : Bool
  translateX : Double
  translateY : Double
  scaleX : Double
  scaleY : Double
}

///|
priv struct BoardRenderGhost {
  id : String
  kind : EntityKind
  x : Int
  y : Int
  translateX : Double
  translateY : Double
  scaleX : Double
  scaleY : Double
  opacity : Double
}

///|
fn is_movable_kind(kind : EntityKind) -> Bool {
  match kind {
    Wall => false
    _ => true
  }
}

///|
fn target_x(target : BoardTarget) -> Double {
  int_to_double(target.x)
}

///|
fn target_y(target : BoardTarget) -> Double {
  int_to_double(target.y)
}

///|
fn merge_target_x(effect : MergeEffect) -> Double {
  int_to_double(effect.targetX)
}

///|
fn merge_target_y(effect : MergeEffect) -> Double {
  int_to_double(effect.targetY)
}

///|
fn motion_dt(motion : BoardMotion?, timestamp : Double) -> Double {
  match motion {
    Some(current) =>
      double_min(
        double_max((timestamp - current.lastUpdatedMs) / 1000.0, 0.0),
        MAX_FRAME_DT,
      )
    None => 0.0
  }
}

///|
fn settled_axis(pos : Double, vel : Double, target : Double) -> Bool {
  double_abs(pos - target) < SNAP_DISTANCE && double_abs(vel) < SNAP_SPEED
}

///|
fn advance_axis(
  pos : Double,
  vel : Double,
  target : Double,
  dt : Double,
) -> AxisMotion {
  if dt <= 0.0 {
    { pos, vel }
  } else {
    let accel = (target - pos) * SPRING_STIFFNESS - vel * SPRING_DAMPING
    let next_vel = vel + accel * dt
    let next_pos = pos + next_vel * dt
    if settled_axis(next_pos, next_vel, target) {
      { pos: target, vel: 0.0 }
    } else {
      { pos: next_pos, vel: next_vel }
    }
  }
}

///|
fn motion_piece_is_settled(piece : MotionPiece, target : BoardTarget) -> Bool {
  settled_axis(piece.x, piece.vx, target_x(target)) &&
  settled_axis(piece.y, piece.vy, target_y(target))
}

///|
fn stationary_piece(target : BoardTarget) -> MotionPiece {
  { x: target_x(target), y: target_y(target), vx: 0.0, vy: 0.0 }
}

///|
fn board_targets(game : GameModel) -> Array[BoardTarget] {
  let targets = [
    {
      id: PLAYER_PIECE_ID,
      x: model_player(game).x,
      y: model_player(game).y,
      kind: None,
      isPlayer: true,
    },
  ]
  for box in model_boxes(game) {
    if is_movable_kind(box.kind) {
      targets.push({
        id: box.id,
        x: box.position.x,
        y: box.position.y,
        kind: Some(box.kind),
        isPlayer: false,
      })
    }
  }
  targets
}

///|
fn board_target_map(game : GameModel) -> Map[String, BoardTarget] {
  let targets : Map[String, BoardTarget] = {}
  for target in board_targets(game) {
    targets[target.id] = target
  }
  targets
}

///|
fn advance_motion_piece(
  piece : MotionPiece,
  target : BoardTarget,
  dt : Double,
) -> MotionPiece {
  let next_x = advance_axis(piece.x, piece.vx, target_x(target), dt)
  let next_y = advance_axis(piece.y, piece.vy, target_y(target), dt)
  { x: next_x.pos, y: next_y.pos, vx: next_x.vel, vy: next_y.vel }
}

///|
fn advance_motion_seed(
  motion : BoardMotion?,
  game : GameModel,
  timestamp : Double,
) -> Map[String, MotionPiece] {
  let targets = board_target_map(game)
  let dt = motion_dt(motion, timestamp)
  match motion {
    None => {
      let pieces : Map[String, MotionPiece] = {}
      for id, target in targets {
        pieces[id] = stationary_piece(target)
      }
      pieces
    }
    Some(current) => {
      let pieces : Map[String, MotionPiece] = {}
      for id, target in targets {
        let piece = match current.pieces.get(id) {
          Some(existing) => advance_motion_piece(existing, target, dt)
          None => stationary_piece(target)
        }
        pieces[id] = piece
      }
      pieces
    }
  }
}

///|
fn merge_source_x(source : MergeSource) -> Double {
  int_to_double(source.x)
}

///|
fn merge_source_y(source : MergeSource) -> Double {
  int_to_double(source.y)
}

///|
fn build_merge_effect(
  target : Box,
  source_a : Box,
  source_b : Box,
) -> MergeEffect {
  {
    targetId: target.id,
    targetX: target.position.x,
    targetY: target.position.y,
    progress: 0.0,
    sourceA: {
      id: source_a.id,
      kind: source_a.kind,
      x: source_a.position.x,
      y: source_a.position.y,
    },
    sourceB: {
      id: source_b.id,
      kind: source_b.kind,
      x: source_b.position.x,
      y: source_b.position.y,
    },
  }
}

///|
fn detect_merge_effect(
  prev_display : GameModel,
  next_display : GameModel,
) -> MergeEffect? {
  let prev_boxes = model_boxes(prev_display).filter(box => {
    is_movable_kind(box.kind)
  })
  let next_boxes = model_boxes(next_display).filter(box => {
    is_movable_kind(box.kind)
  })
  let removed = prev_boxes.filter(prev_box => {
    next_boxes.search_by(next_box => next_box.id == prev_box.id) is None
  })
  let added = next_boxes.filter(next_box => {
    prev_boxes.search_by(prev_box => prev_box.id == next_box.id) is None
  })
  if removed.length() == 2 && added.length() == 1 {
    Some(build_merge_effect(added[0], removed[0], removed[1]))
  } else {
    None
  }
}

///|
fn advance_merge_effect(effect : MergeEffect, dt : Double) -> MergeEffect? {
  let progress = double_min(effect.progress + dt / MERGE_DURATION, 1.0)
  if progress >= 1.0 {
    None
  } else {
    Some({ ..effect, progress, })
  }
}

///|
fn advance_merge_effects(
  motion : BoardMotion?,
  timestamp : Double,
) -> Array[MergeEffect] {
  match motion {
    None => []
    Some(current) => {
      let dt = motion_dt(motion, timestamp)
      let next = []
      for effect in current.merges {
        match advance_merge_effect(effect, dt) {
          Some(active) => next.push(active)
          None => ()
        }
      }
      next
    }
  }
}

///|
fn build_motion_from_seed(
  seed : Map[String, MotionPiece],
  game : GameModel,
  timestamp : Double,
  merges? : Array[MergeEffect] = [],
) -> BoardMotion? {
  let pieces : Map[String, MotionPiece] = {}
  let mut active = merges.length() > 0
  for target in board_targets(game) {
    let piece = match seed.get(target.id) {
      Some(existing) => existing
      None => stationary_piece(target)
    }
    if !motion_piece_is_settled(piece, target) {
      active = true
    }
    pieces[target.id] = piece
  }
  if active {
    Some({ lastUpdatedMs: timestamp, pieces, merges })
  } else {
    None
  }
}

///|
fn same_board_shape(left : GameModel, right : GameModel) -> Bool {
  model_level_id(left) == model_level_id(right) &&
  model_width(left) == model_width(right) &&
  model_height(left) == model_height(right)
}

///|
fn same_board_pose(left : GameModel, right : GameModel) -> Bool {
  model_player(left) == model_player(right) &&
  model_boxes(left) == model_boxes(right) &&
  model_targets(left) == model_targets(right) &&
  model_is_solved(left) == model_is_solved(right) &&
  model_move_count(left) == model_move_count(right)
}

///|
fn step_delta(prev : AppModel, next : AppModel) -> Int {
  let delta = current_display_step(next) - current_display_step(prev)
  if delta < 0 {
    -delta
  } else {
    delta
  }
}

///|
fn should_animate_transition(
  prev : AppModel,
  next : AppModel,
  prev_display : GameModel,
  next_display : GameModel,
) -> Bool {
  prev.viewMode == Play &&
  next.viewMode == Play &&
  !same_board_pose(prev_display, next_display) &&
  same_board_shape(prev_display, next_display) &&
  step_delta(prev, next) <= 1
}

///|
fn sync_board_motion(prev : AppModel, next : AppModel) -> AppModel {
  if next.viewMode != Play {
    { ..next, boardMotion: None }
  } else if prev.viewMode != Play {
    { ..next, boardMotion: None }
  } else {
    let prev_display = display_game(prev)
    let next_display = display_game(next)
    if should_animate_transition(prev, next, prev_display, next_display) {
      let now = now_perf_millis()
      let seed = advance_motion_seed(prev.boardMotion, prev_display, now)
      let merges = advance_merge_effects(prev.boardMotion, now)
      match detect_merge_effect(prev_display, next_display) {
        Some(effect) => merges.push(effect)
        None => ()
      }
      {
        ..next,
        boardMotion: build_motion_from_seed(seed, next_display, now, merges~),
      }
    } else if !same_board_pose(prev_display, next_display) {
      { ..next, boardMotion: None }
    } else {
      next
    }
  }
}

///|
fn step_board_motion(model : AppModel, timestamp : Double) -> AppModel {
  guard model.viewMode == Play else { { ..model, boardMotion: None } }
  match model.boardMotion {
    None => model
    Some(current) => {
      let seed = advance_motion_seed(
        Some(current),
        display_game(model),
        timestamp,
      )
      let merges = advance_merge_effects(Some(current), timestamp)
      {
        ..model,
        boardMotion: build_motion_from_seed(
          seed,
          display_game(model),
          timestamp,
          merges~,
        ),
      }
    }
  }
}

///|
fn piece_stretch(piece : MotionPiece) -> (Double, Double) {
  let speed_x = double_abs(piece.vx)
  let speed_y = double_abs(piece.vy)
  let speed = double_min(speed_x + speed_y, 6.0)
  if speed < 0.02 {
    (1.0, 1.0)
  } else {
    let stretch = 1.0 + speed * 0.038
    let squash = double_max(1.0 - speed * 0.024, 0.84)
    if speed_x >= speed_y {
      (stretch, squash)
    } else {
      (squash, stretch)
    }
  }
}

///|
fn merge_ease(progress : Double) -> Double {
  1.0 - (1.0 - progress) * (1.0 - progress)
}

///|
fn merge_birth_scale(progress : Double) -> Double {
  let eased = merge_ease(progress)
  0.82 + eased * 0.18 + double_sin(progress * MERGE_PI) * 0.12 * (1.0 - eased)
}

///|
fn merge_ghost_scale(progress : Double) -> Double {
  1.0 - merge_ease(progress) * 0.42
}

///|
fn merge_ghost_opacity(progress : Double) -> Double {
  double_max(0.0, 0.78 - merge_ease(progress) * 0.78)
}

///|
fn merge_source_translate_x(
  effect : MergeEffect,
  source : MergeSource,
) -> Double {
  (merge_target_x(effect) - merge_source_x(source)) *
  100.0 *
  merge_ease(effect.progress)
}

///|
fn merge_source_translate_y(
  effect : MergeEffect,
  source : MergeSource,
) -> Double {
  (merge_target_y(effect) - merge_source_y(source)) *
  100.0 *
  merge_ease(effect.progress)
}

///|
fn merge_birth_scale_for(motion : BoardMotion?, target_id : String) -> Double {
  match motion {
    None => 1.0
    Some(current) =>
      match current.merges.search_by(effect => effect.targetId == target_id) {
        Some(index) => merge_birth_scale(current.merges[index].progress)
        None => 1.0
      }
  }
}

///|
fn board_render_pieces(
  game : GameModel,
  hovered_box_id : String?,
  motion : BoardMotion?,
) -> Array[BoardRenderPiece] {
  let render_pieces = []
  for target in board_targets(game) {
    let piece = match motion {
      Some(current) =>
        match current.pieces.get(target.id) {
          Some(existing) => existing
          None => stationary_piece(target)
        }
      None => stationary_piece(target)
    }
    let (scale_x, scale_y) = piece_stretch(piece)
    let merge_scale = if target.isPlayer {
      1.0
    } else {
      merge_birth_scale_for(motion, target.id)
    }
    render_pieces.push({
      id: target.id,
      x: target.x,
      y: target.y,
      kind: target.kind,
      isPlayer: target.isPlayer,
      hovered: match hovered_box_id {
        Some(id) => !target.isPlayer && id == target.id
        None => false
      },
      translateX: (piece.x - target_x(target)) * 100.0,
      translateY: (piece.y - target_y(target)) * 100.0,
      scaleX: scale_x * merge_scale,
      scaleY: scale_y * merge_scale,
    })
  }
  render_pieces
}

///|
fn merge_ghosts(motion : BoardMotion?) -> Array[BoardRenderGhost] {
  match motion {
    None => []
    Some(current) => {
      let ghosts = []
      for effect in current.merges {
        let opacity = merge_ghost_opacity(effect.progress)
        let scale = merge_ghost_scale(effect.progress)
        ghosts.push({
          id: "merge-a-\{effect.targetId}-\{effect.sourceA.id}",
          kind: effect.sourceA.kind,
          x: effect.sourceA.x,
          y: effect.sourceA.y,
          translateX: merge_source_translate_x(effect, effect.sourceA),
          translateY: merge_source_translate_y(effect, effect.sourceA),
          scaleX: scale,
          scaleY: scale,
          opacity,
        })
        ghosts.push({
          id: "merge-b-\{effect.targetId}-\{effect.sourceB.id}",
          kind: effect.sourceB.kind,
          x: effect.sourceB.x,
          y: effect.sourceB.y,
          translateX: merge_source_translate_x(effect, effect.sourceB),
          translateY: merge_source_translate_y(effect, effect.sourceB),
          scaleX: scale,
          scaleY: scale,
          opacity,
        })
      }
      ghosts
    }
  }
}

///|
#cfg(target="js")
extern "js" fn int_to_double(value : Int) -> Double = "value => value"

///|
#cfg(target="js")
extern "js" fn double_abs(value : Double) -> Double = "value => Math.abs(value)"

///|
#cfg(target="js")
extern "js" fn double_max(left : Double, right : Double) -> Double = "(left, right) => Math.max(left, right)"

///|
#cfg(target="js")
extern "js" fn double_min(left : Double, right : Double) -> Double = "(left, right) => Math.min(left, right)"

///|
#cfg(target="js")
extern "js" fn double_sin(value : Double) -> Double = "value => Math.sin(value)"

///|
#cfg(target="js")
extern "js" fn now_perf_millis() -> Double = "() => performance.now()"
