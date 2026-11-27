///|
test "a rectangular room loads as a square with its doorway connected" {
  let room = {
    width: 3,
    height: 5,
    openings: { ..closed_space_openings(), right: Some(opening(2, "0:host")), },
    boxes: [term_box("original", atom("A"), 1, 3)],
    targets: [],
  }
  let level = make_space_level(
    9006,
    "Square room",
    "",
    0,
    { space: 1, pos: pos(2, 2), },
    [
      {
        ..default_space(width=7, height=4),
        boxes: [space_box("host", 1, 3, 2)],
      },
      room,
    ],
  )
  let legacy = { ..level, spaces: [level.spaces[0], room], }
  let loaded = load_level(save_level(legacy)).unwrap()
  assert_true(loaded == level)
  assert_eq(loaded.width, 7)
  assert_eq(loaded.height, 4)
  let expanded = loaded.spaces[1]
  assert_eq(expanded.width, 5)
  assert_eq(expanded.height, 5)
  assert_true(expanded.boxes[0] == room.boxes[0])
  assert_true(
    expanded.boxes.any(box => box.kind == Wall && box.position == pos(4, 1)),
  )

  let exited = apply_replay(loaded, [Right, Right, Right])
  assert_eq(model_move_count(exited), 3)
  assert_eq(model_player_space(exited), 0)
  assert_true(model_player(exited) == pos(4, 2))
}

///|
test "linking and editing a room keeps its side lengths equal" {
  let level = Level::new_level().add_space()
  let draft = level.resize_space(1, Y, 5)
  assert_eq(draft.spaces[1].width, 6)
  assert_eq(draft.spaces[1].height, 5)
  let linked = draft.update_space_cell(0, pos(2, 2), Box, SpaceBox(1))
  assert_eq(linked.spaces[1].width, 6)
  assert_eq(linked.spaces[1].height, 6)
  let resized = linked.resize_space(1, X, 5)
  assert_eq(resized.spaces[1].width, 5)
  assert_eq(resized.spaces[1].height, 5)
  let inserted = resized.insert_space_grid(1, X, 1)
  assert_eq(inserted.spaces[1].width, 6)
  assert_eq(inserted.spaces[1].height, 6)
  let deleted = inserted.delete_space_grid(1, Y)
  assert_eq(deleted.spaces[1].width, 5)
  assert_eq(deleted.spaces[1].height, 5)
}
