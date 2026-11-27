///|
fn cyclic_animation_start() -> AppModel raise {
  let levels = get_levels()
  guard levels.search_by(level => level.id == 17) is Some(index) else {
    fail("missing the cyclic sandbox")
  }
  let game = update_model(reset_level(levels[index]), Right)
  {
    ..initial_app_model({ width: 1440, height: 1000, }, [], Map([])),
    viewMode: Play,
    gameModel: game,
  }
}

///|
fn assert_near(left : Double, right : Double) -> Unit raise {
  assert_true((left - right).abs() < 0.000001)
}

///|
test "a rectangular child and its parent share the same portal geometry" {
  let host = cell_pose({ x: 4, y: 3, })
  let relative = room_inside_host(host, 5, 3)
  assert_near(relative.x, 4.0)
  assert_near(relative.y, 3.2)
  let parent : RoomProjection = { x: -91.0, y: 16.0, cell: 51.0, }
  let child = parent.project_room(relative)
  let reconstructed = child.parent_room(relative)
  assert_near(reconstructed.x, parent.x)
  assert_near(reconstructed.y, parent.y)
  assert_near(reconstructed.cell, parent.cell)
}

///|
test "undo retargets the portal and camera from the current frame" {
  let start = cyclic_animation_start()
  let entered_game = update_model(start.gameModel, Right)
  let entered = sync_scene_motion(
    start,
    { ..start, gameModel: entered_game, },
    0.0,
  )
  let halfway = step_play_animations(entered, 106.0)
  let reversed = sync_scene_motion(
    halfway,
    { ..halfway, gameModel: undo(entered_game), },
    106.0,
  )
  let before_actor = halfway.actorMotions[0].pose(106.0)
  let after_actor = reversed.actorMotions[0].pose(106.0)
  assert_near(before_actor.x, after_actor.x)
  assert_near(before_actor.y, after_actor.y)
  assert_near(before_actor.size, after_actor.size)

  let entered_fit = fit_play_board(halfway, entered_game)
  let reversed_fit = fit_play_board(reversed, reversed.gameModel)
  let seen_child = current_camera(
    halfway,
    resting_camera(entered_game, entered_fit, true),
  )
  let seen_parent = current_camera(
    reversed,
    resting_camera(reversed.gameModel, reversed_fit, true),
  )
  let geometry = room_inside_host(cell_pose({ x: 3, y: 3, }), 7, 7)
  let child_during_undo = seen_parent.project_room(geometry)
  assert_near(child_during_undo.x, seen_child.x)
  assert_near(child_during_undo.y, seen_child.y)
  assert_near(child_during_undo.cell, seen_child.cell)
}

///|
test "a move inside the room starts while the entry camera is still moving" {
  let start = cyclic_animation_start()
  let nested = update_model(start.gameModel, Right)
  let entered = sync_scene_motion(start, { ..start, gameModel: nested, }, 0.0)
  let halfway = step_play_animations(entered, 145.0)
  let next = sync_scene_motion(
    halfway,
    { ..halfway, gameModel: update_model(nested, Down), },
    145.0,
  )
  let actor = next.actorMotions[0]
  let old_pose = halfway.actorMotions[0].pose(145.0)
  let new_pose = actor.pose(145.0)
  assert_near(new_pose.x, old_pose.x)
  assert_near(new_pose.y, old_pose.y)
  assert_true(next.cameraMotion is Some(_))
  assert_true(actor.pose(175.0).y > new_pose.y)
  assert_eq(actor.destination.pos.y, 4)
}
