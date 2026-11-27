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
    openings: { top: None, right: None, bottom: None, left: None, },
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
    { space: 0, pos: { x: 1, y: 1, }, },
    [
      { id: "space_box", kind: SpaceBox(1), position: { x: 2, y: 1, }, },
      { id: "wall", kind: Wall, position: { x: 3, y: 1, }, },
    ],
    [],
    {
      top: None,
      right: None,
      bottom: None,
      left: Some(opening(1, "0:space_box")),
    },
  )
  let entered = update_model(reset_level(level), Right)

  assert_eq(snapshot_active_space_id(entered.snapshot), 1)
  assert_true(entered.snapshot.playerLoc.pos == { x: 0, y: 1, })
  assert_eq(entered.snapshot.width, 3)
  assert_eq(entered.snapshot.height, 3)
}

///|
test "update_model pushes space box before entering it" {
  let level = movement_test_level(
    { space: 0, pos: { x: 1, y: 1, }, },
    [{ id: "space_box", kind: SpaceBox(1), position: { x: 2, y: 1, }, }],
    [],
    {
      top: None,
      right: None,
      bottom: None,
      left: Some(opening(1, "0:space_box")),
    },
  )
  let pushed = update_model(reset_level(level), Right)

  assert_eq(snapshot_active_space_id(pushed.snapshot), 0)
  assert_true(pushed.snapshot.playerLoc.pos == { x: 2, y: 1, })
  assert_true(
    pushed.snapshot.spaces[0].boxes ==
    [{ id: "space_box", kind: SpaceBox(1), position: { x: 3, y: 1, }, }],
  )
}

///|
test "update_model exits child space through matching opening" {
  let level = movement_test_level(
    { space: 1, pos: { x: 1, y: 2, }, },
    [{ id: "space_box", kind: SpaceBox(1), position: { x: 2, y: 1, }, }],
    [],
    {
      top: None,
      right: None,
      bottom: Some(opening(1, "0:space_box")),
      left: None,
    },
  )
  let exited = update_model(reset_level(level), Down)

  assert_eq(snapshot_active_space_id(exited.snapshot), 0)
  assert_true(exited.snapshot.playerLoc.pos == { x: 2, y: 2, })
  assert_eq(exited.snapshot.width, 5)
  assert_eq(exited.snapshot.height, 4)
}

///|
test "update_model pushes box into child space after portal is pinned" {
  let level = movement_test_level(
    { space: 0, pos: { x: 0, y: 1, }, },
    [
      { id: "push_box", kind: Term(Atom("A")), position: { x: 1, y: 1, }, },
      { id: "space_box", kind: SpaceBox(1), position: { x: 2, y: 1, }, },
      { id: "wall", kind: Wall, position: { x: 3, y: 1, }, },
    ],
    [],
    {
      top: None,
      right: None,
      bottom: None,
      left: Some(opening(1, "0:space_box")),
    },
  )
  let pushed = update_model(reset_level(level), Right)

  assert_eq(snapshot_active_space_id(pushed.snapshot), 0)
  assert_true(pushed.snapshot.playerLoc.pos == { x: 1, y: 1, })
  assert_true(
    pushed.snapshot.spaces[1].boxes ==
    [{ id: "push_box", kind: Term(Atom("A")), position: { x: 0, y: 1, }, }],
  )
  assert_true(
    pushed.snapshot.spaces[0].boxes ==
    [
      { id: "space_box", kind: SpaceBox(1), position: { x: 2, y: 1, }, },
      { id: "wall", kind: Wall, position: { x: 3, y: 1, }, },
    ],
  )
}

///|
test "update_model pushes box out of child space through opening" {
  let level = movement_test_level(
    { space: 1, pos: { x: 1, y: 1, }, },
    [{ id: "space_box", kind: SpaceBox(1), position: { x: 2, y: 1, }, }],
    [{ id: "push_box", kind: Term(Atom("A")), position: { x: 0, y: 1, }, }],
    {
      top: None,
      right: None,
      bottom: None,
      left: Some(opening(1, "0:space_box")),
    },
  )
  let pushed = update_model(reset_level(level), Left)

  assert_eq(snapshot_active_space_id(pushed.snapshot), 1)
  assert_true(pushed.snapshot.playerLoc.pos == { x: 0, y: 1, })
  assert_true(pushed.snapshot.spaces[1].boxes == [])
  assert_true(
    pushed.snapshot.spaces[0].boxes ==
    [
      { id: "space_box", kind: SpaceBox(1), position: { x: 2, y: 1, }, },
      { id: "push_box", kind: Term(Atom("A")), position: { x: 1, y: 1, }, },
    ],
  )
}

///|
test "update_model can enter a self-referential space" {
  let level = make_space_level(
    9002,
    "Cyclic",
    "self cycle",
    0,
    { space: 0, pos: { x: 3, y: 1, }, },
    [
      {
        width: 5,
        height: 3,
        openings: {
          top: None,
          right: None,
          bottom: None,
          left: Some(opening(1, "0:self_box")),
        },
        boxes: [
          { id: "self_box", kind: SpaceBox(0), position: { x: 4, y: 1, }, },
        ],
        targets: [],
      },
    ],
  )
  let entered = update_model(reset_level(level), Right)

  assert_eq(snapshot_active_space_id(entered.snapshot), 0)
  assert_true(entered.snapshot.playerLoc.pos == { x: 0, y: 1, })
  assert_eq(entered.snapshot.playerLoc.viewTrail.length(), 1)
}

///|
test "update_model can exit a self-referential space" {
  let level = make_space_level(
    9003,
    "Cyclic Exit",
    "self cycle exit",
    0,
    { space: 0, pos: { x: 3, y: 1, }, },
    [
      {
        width: 5,
        height: 3,
        openings: {
          top: None,
          right: None,
          bottom: None,
          left: Some(opening(1, "0:self_box")),
        },
        boxes: [
          { id: "self_box", kind: SpaceBox(0), position: { x: 4, y: 1, }, },
        ],
        targets: [],
      },
    ],
  )
  let entered = update_model(reset_level(level), Right)
  let exited = update_model(entered, Left)

  assert_eq(snapshot_active_space_id(exited.snapshot), 0)
  assert_true(exited.snapshot.playerLoc.pos == { x: 3, y: 1, })
  assert_eq(exited.snapshot.playerLoc.viewTrail.length(), 0)
}

///|
test "update_model can expand a mutually recursive outer instance" {
  let level = make_space_level(
    9004,
    "Mutual Recursion",
    "two-space cycle",
    0,
    { space: 0, pos: { x: 0, y: 1, }, },
    [
      {
        width: 5,
        height: 3,
        openings: {
          top: None,
          right: None,
          bottom: None,
          left: Some(opening(1, "1:box_back")),
        },
        boxes: [
          { id: "box_forward", kind: SpaceBox(1), position: { x: 4, y: 1, }, },
        ],
        targets: [],
      },
      {
        width: 5,
        height: 3,
        openings: {
          top: None,
          right: None,
          bottom: None,
          left: Some(opening(1, "0:box_forward")),
        },
        boxes: [
          { id: "box_back", kind: SpaceBox(0), position: { x: 4, y: 1, }, },
        ],
        targets: [],
      },
    ],
  )
  let expanded = update_model(reset_level(level), Left)

  assert_eq(snapshot_active_space_id(expanded.snapshot), 1)
  assert_true(expanded.snapshot.playerLoc.pos == { x: 3, y: 1, })
  assert_eq(expanded.snapshot.playerLoc.viewTrail.length(), 1)
  guard model_last_move(expanded)
    is Some({ player: { crossing: Some(crossing), .. }, .. }) else {
    fail("expected a portal crossing")
  }
  assert_false(crossing.entering)
  assert_true(crossing.side == LeftSide)
  assert_eq(crossing.portal.parentSpace, 1)
}

///|
test "cyclic sandbox records the portal even when both rooms share a space id" {
  let start = reset_level(level_cyclic_sandbox())
  let pushed = update_model(start, Right)
  guard model_last_move(pushed)
    is Some(
      { player: { crossing: None, .. }, boxes: [{ id: "loop_a", travel, .. }], },
    ) &&
    travel.crossing is Some(crossing) else {
    fail("expected A to cross the self portal while the player stays outside")
  }
  assert_eq(travel.from.space, travel.to.space)
  assert_true(travel.from.instance != travel.to.instance)
  assert_eq(crossing.portal.hostPosition.x, 3)
  assert_true(crossing.entering && crossing.side == LeftSide)
  assert_eq(travel.from.pos.x, 2)
  assert_eq(travel.to.pos.x, 0)

  let entered = update_model(pushed, Right)
  guard model_last_move(entered)
    is Some({ player: { crossing: Some(crossing), .. }, .. }) else {
    fail("expected the player to enter the same portal")
  }
  assert_true(crossing.entering)

  let expanded = update_model(update_model(start, Left), Left)
  guard model_last_move(expanded)
    is Some({ player: { crossing: Some(crossing), .. }, .. }) else {
    fail("expected the player to exit to an outer copy")
  }
  assert_false(crossing.entering)
  assert_true(crossing.side == LeftSide)
  assert_eq(model_player_nesting_depth(expanded), 1)
}

///|
test "a cross-portal merge can use an instance created by the move" {
  let level = movement_test_level(
    { space: 0, pos: { x: 0, y: 1, }, },
    [
      { id: "a", kind: Term(Atom("A")), position: { x: 1, y: 1, }, },
      { id: "space_box", kind: SpaceBox(1), position: { x: 2, y: 1, }, },
      { id: "pin", kind: Wall, position: { x: 3, y: 1, }, },
    ],
    [
      { id: "b", kind: Term(Atom("B")), position: { x: 0, y: 1, }, },
      { id: "wall", kind: Wall, position: { x: 1, y: 1, }, },
    ],
    {
      top: None,
      right: None,
      bottom: None,
      left: Some(opening(1, "0:space_box")),
    },
  )
  let merged = update_model(reset_level(level), Right)
  guard find_box_in_space_by_id(merged.snapshot, 1, "a-b") is Some(box) else {
    fail("expected the merged proposition in the child room")
  }
  assert_true(box.kind == Term(And(Atom("A"), Atom("B"))))
  guard model_last_move(merged) is Some({ boxes: [a, b], .. }) else {
    fail("expected a trace for both merge inputs")
  }
  assert_true(a.travel.crossing is Some(_))
  assert_true(a.mergedInto == Some("a-b") && b.mergedInto == Some("a-b"))
}

///|
test "saving and restoring a backup preserves undo and replay" {
  let initial = reset_level(level_axiom())
  let first = update_model(initial, Right)
  let saved = create_backup(first, 73)
  assert_eq(model_move_count(undo(saved)), 0)
  let later = update_model(saved, Right)
  let restored = restore_backup(later, 73)
  assert_eq(model_move_count(restored), 1)
  assert_true(model_player(index_history(restored, 0)) == model_player(initial))
  assert_eq(model_move_count(undo(restored)), 0)
}
