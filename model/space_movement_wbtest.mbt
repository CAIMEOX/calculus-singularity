///|
fn movement_test_level(
  player_start : LocatedPosition,
  root_boxes : Array[Box],
  child_boxes : Array[Box],
  child_openings : SpaceOpenings,
) -> Level {
  let root_space : Space = {
    width: 5,
    height: 4,
    openings: { top: None, right: None, bottom: None, left: None },
    boxes: root_boxes,
    targets: [],
  }
  let child_space : Space = {
    width: 3,
    height: 3,
    openings: child_openings,
    boxes: child_boxes,
    targets: [],
  }
  make_space_level(9001, "Space Movement", "whitebox test", 0, player_start, [
    root_space, child_space,
  ])
}

///|
test "update_model enters child space after blocked space box" {
  let level = movement_test_level(
    { space: 0, pos: { x: 1, y: 1 } },
    [
      { id: "space_box", kind: SpaceBox(1), position: { x: 2, y: 1 } },
      { id: "wall", kind: Wall, position: { x: 3, y: 1 } },
    ],
    [],
    { top: None, right: None, bottom: None, left: Some(1) },
  )
  let entered = update_model(reset_level(level), Right)

  assert_eq(entered.snapshot.playerLoc.space, 1)
  assert_true(entered.snapshot.playerLoc.pos == { x: 0, y: 1 })
  assert_eq(entered.snapshot.width, 3)
  assert_eq(entered.snapshot.height, 3)
}

///|
test "update_model pushes space box before entering it" {
  let level = movement_test_level(
    { space: 0, pos: { x: 1, y: 1 } },
    [{ id: "space_box", kind: SpaceBox(1), position: { x: 2, y: 1 } }],
    [],
    { top: None, right: None, bottom: None, left: Some(1) },
  )
  let pushed = update_model(reset_level(level), Right)

  assert_eq(pushed.snapshot.playerLoc.space, 0)
  assert_true(pushed.snapshot.playerLoc.pos == { x: 2, y: 1 })
  assert_true(
    pushed.snapshot.spaces[0].boxes ==
    [{ id: "space_box", kind: SpaceBox(1), position: { x: 3, y: 1 } }],
  )
}

///|
test "update_model exits child space through matching opening" {
  let level = movement_test_level(
    { space: 1, pos: { x: 1, y: 2 } },
    [{ id: "space_box", kind: SpaceBox(1), position: { x: 2, y: 1 } }],
    [],
    { top: None, right: None, bottom: Some(1), left: None },
  )
  let exited = update_model(reset_level(level), Down)

  assert_eq(exited.snapshot.playerLoc.space, 0)
  assert_true(exited.snapshot.playerLoc.pos == { x: 2, y: 2 })
  assert_eq(exited.snapshot.width, 5)
  assert_eq(exited.snapshot.height, 4)
}

///|
test "update_model pushes box into child space after portal is pinned" {
  let level = movement_test_level(
    { space: 0, pos: { x: 0, y: 1 } },
    [
      { id: "push_box", kind: Term(Atom("A")), position: { x: 1, y: 1 } },
      { id: "space_box", kind: SpaceBox(1), position: { x: 2, y: 1 } },
      { id: "wall", kind: Wall, position: { x: 3, y: 1 } },
    ],
    [],
    { top: None, right: None, bottom: None, left: Some(1) },
  )
  let pushed = update_model(reset_level(level), Right)

  assert_eq(pushed.snapshot.playerLoc.space, 0)
  assert_true(pushed.snapshot.playerLoc.pos == { x: 1, y: 1 })
  assert_true(
    pushed.snapshot.spaces[1].boxes ==
    [{ id: "push_box", kind: Term(Atom("A")), position: { x: 0, y: 1 } }],
  )
  assert_true(
    pushed.snapshot.spaces[0].boxes ==
    [
      { id: "space_box", kind: SpaceBox(1), position: { x: 2, y: 1 } },
      { id: "wall", kind: Wall, position: { x: 3, y: 1 } },
    ],
  )
}

///|
test "update_model pushes box out of child space through opening" {
  let level = movement_test_level(
    { space: 1, pos: { x: 1, y: 1 } },
    [{ id: "space_box", kind: SpaceBox(1), position: { x: 2, y: 1 } }],
    [{ id: "push_box", kind: Term(Atom("A")), position: { x: 0, y: 1 } }],
    { top: None, right: None, bottom: None, left: Some(1) },
  )
  let pushed = update_model(reset_level(level), Left)

  assert_eq(pushed.snapshot.playerLoc.space, 1)
  assert_true(pushed.snapshot.playerLoc.pos == { x: 0, y: 1 })
  assert_true(pushed.snapshot.spaces[1].boxes == [])
  assert_true(
    pushed.snapshot.spaces[0].boxes ==
    [
      { id: "space_box", kind: SpaceBox(1), position: { x: 2, y: 1 } },
      { id: "push_box", kind: Term(Atom("A")), position: { x: 1, y: 1 } },
    ],
  )
}
