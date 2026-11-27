///|
let prepare_projection_application : Array[Direction] = [
  Right,
  Right,
  Right,
  Down,
  Down,
  Right,
  Left,
  Up,
  Up,
  Left,
  Left,
  Left,
  Up,
  Up,
  Right,
]

///|
test "the goal-free abstraction projects and merges both outside boxes" {
  let level = level_lambda_abstraction()
  assert_true(level.spaces[1].targets.is_empty())
  assert_eq(level.spaces[1].width, level.spaces[1].height)
  assert_eq(model_parameter_box(reset_level(level), 1), Some("assumption"))
  let ready = apply_replay(level, prepare_projection_application)
  let parameter = conj(atom("A"), atom("B"))
  assert_true(
    model_space_abstraction(ready, 1) == Some((parameter, Some(atom("A")))),
  )
  assert_false(model_is_solved(ready))
  assert_eq(model_player_space(ready), 0)

  let applied = update_model(ready, Down)
  assert_eq(
    model_move_count(applied),
    prepare_projection_application.length() + 1,
  )
  assert_true(model_player(applied) == pos(4, 2))
  assert_true(
    model_boxes(applied).any(box => {
      box.id == "outer_argument-projection_room" &&
      box.position == pos(4, 3) &&
      box.kind == Term(atom("A"))
    }),
  )
  assert_false(
    model_boxes(applied).any(box => {
      box.id == "projection_room" || box.id == "outer_argument"
    }),
  )
  assert_true(model_space(applied, 1) == model_space(ready, 1))
  assert_true(
    find_portal(applied.snapshot.portals, "0:projection_room") is None,
  )
  guard model_last_move(applied) is Some({ boxes: [argument, room], .. }) else {
    fail("expected a merge trace for the argument and the room")
  }
  assert_true(argument.mergedInto == Some("outer_argument-projection_room"))
  assert_true(
    room.mergedInto == argument.mergedInto && room.kind is SpaceBox(1),
  )
  assert_true(undo(applied).snapshot == ready.snapshot)
  assert_true(model_is_solved(applied))
}

///|
test "application waits for a single formula and uses the player's result" {
  let level = level_lambda_abstraction()
  let unready = apply_replay(level, [Up, Up, Right])
  assert_true(model_space_abstraction(unready, 1) is Some((_, None)))
  assert_true(physical_equal(update_model(unready, Down), unready))

  let space = level.spaces[1]
  let boxes = space.boxes.map(box => {
    if box.id == "projection" {
      { ..box, kind: Token(Pi2), }
    } else {
      box
    }
  })
  let level = sync_space(level, 1, { ..space, boxes, })
  let ready = apply_replay(level, prepare_projection_application)
  assert_true(
    model_space_abstraction(ready, 1) ==
    Some((conj(atom("A"), atom("B")), Some(atom("B")))),
  )
  let applied = update_model(ready, Down)
  assert_true(
    model_boxes(applied).any(box => {
      box.position == pos(4, 3) && box.kind == Term(atom("B"))
    }),
  )
  assert_false(model_is_solved(applied))
}

///|
test "a ready abstraction rejects a mismatched parameter" {
  let level = level_lambda_abstraction()
  let space = level.spaces[0]
  let boxes = space.boxes.map(box => {
    if box.id == "outer_argument" {
      { ..box, kind: Term(conj(atom("B"), atom("A"))), }
    } else {
      box
    }
  })
  let level = sync_space(level, 0, { ..space, boxes, })
  let game = apply_replay(level, prepare_projection_application)
  assert_true(model_space_abstraction(game, 1) is Some((_, Some(_))))
  assert_true(physical_equal(update_model(game, Down), game))
}

///|
test "a solid face is blocked when several interior formulas remain" {
  let level = level_lambda_abstraction()
  let space = level.spaces[1]
  let level = sync_space(level, 1, {
    ..space,
    boxes: [..space.boxes, term_box("other_result", atom("B"), 5, 3)],
  })
  let game = apply_replay(level, prepare_projection_application)
  assert_eq(model_move_count(game), prepare_projection_application.length())
  assert_true(model_space_abstraction(game, 1) is Some((_, None)))
  assert_true(physical_equal(update_model(game, Down), game))
}

///|
fn abstraction_at_opening(parameter : Formula, contents : Array[Box]) -> Level {
  make_space_level(
    9005,
    "Abstraction opening",
    "",
    0,
    { space: 0, pos: pos(1, 1), },
    [
      walled_room({
        width: 5,
        height: 3,
        openings: closed_space_openings(),
        boxes: [
          space_box("room", 1, 3, 1),
          term_box("argument", parameter, 2, 1),
        ],
        targets: [],
      }),
      walled_room({
        width: 5,
        height: 5,
        openings: {
          ..closed_space_openings(),
          left: Some(opening(1, "0:room")),
        },
        boxes: contents,
        targets: [],
      }),
    ],
    abstractions=[{ space: 1, parameter, parameterBoxId: None, }],
  )
}

///|
test "an open face shifts the interior line with several boxes present" {
  let level = abstraction_at_opening(atom("A"), [
    term_box("first", atom("C"), 0, 1),
    term_box("second", atom("D"), 1, 1),
    term_box("off_ray", atom("B"), 3, 2),
  ])
  let start = reset_level(level)
  let game = update_model(start, Right)
  let inner = model_space(game, 1).unwrap()
  for
    (id, expected) in [
      ("argument", pos(0, 1)),
      ("first", pos(1, 1)),
      ("second", pos(2, 1)),
      ("off_ray", pos(3, 2)),
    ] {
    assert_true(
      inner.boxes.any(box => box.id == id && box.position == expected),
    )
  }
  assert_true(
    inner.boxes.any(box => box.id == "argument" && box.kind == Term(atom("A"))),
  )
}

///|
test "a pinned open face merges with the first interior entity" {
  let level = abstraction_at_opening(conj(atom("A"), atom("B")), [
    token_box("first", Pi1, 0, 1),
    term_box("second", atom("C"), 1, 1),
    wall_box("stop", 2, 1),
  ])
  let game = apply_replay(level, [Right])
  let inner = model_space(game, 1).unwrap()
  assert_eq(model_move_count(game), 1)
  assert_true(
    inner.boxes.any(box => {
      box.position == pos(0, 1) && box.kind == Term(atom("A"))
    }),
  )
  assert_true(
    inner.boxes.any(box => box.id == "second" && box.position == pos(1, 1)),
  )
  assert_true(model_space_abstraction(game, 1) is Some((_, None)))
}

///|
test "a clogged opening checks the first entity" {
  let level = abstraction_at_opening(atom("A"), [
    token_box("first", Pi1, 0, 1),
    term_box("second", imp(atom("A"), atom("C")), 1, 1),
    wall_box("stop", 2, 1),
  ])
  let game = reset_level(level)
  assert_true(physical_equal(update_model(game, Right), game))
}

///|
test "a blocked doorway cannot apply a ready abstraction" {
  let level = abstraction_at_opening(atom("A"), [
    wall_box("stop", 0, 1),
    term_box("body", atom("B"), 3, 2),
  ])
  let game = reset_level(level)
  assert_true(model_space_abstraction(game, 1) is Some((_, Some(_))))
  assert_true(physical_equal(update_model(game, Right), game))
}

///|
test "the lambda abstraction can be played after a level export and share" {
  let level = level_lambda_abstraction()
  let moves = [..prepare_projection_application, Down]
  let exported = load_level(save_level(level)).unwrap()
  assert_true(exported == level)
  let shared = load_shared_level(save_shared_level(level)).unwrap()
  let parameter = model_parameter_box(reset_level(shared), 1).unwrap()
  assert_true(
    shared.spaces[1].boxes.any(box => {
      box.id == parameter && box.kind == Term(conj(atom("A"), atom("B")))
    }),
  )
  let solved = apply_replay(shared, moves)
  assert_eq(model_move_count(solved), moves.length())
  assert_true(model_is_solved(solved))

  let ready = apply_replay(level, prepare_projection_application)
  let draft = model_to_level(ready, level)
  let shared_draft = load_shared_level(save_shared_level(draft)).unwrap()
  assert_true(model_is_solved(apply_replay(shared_draft, [Down])))
}

///|
fn projection_layout_key(game : GameModel) -> String {
  let player = model_player(game)
  let pieces = game.snapshot.spaces[1].boxes
    .filter(box => box.kind != Wall)
    .map(box => "\{box.id}@\{box.position.x},\{box.position.y}")
  pieces.sort()
  "\{player.x},\{player.y}:\{pieces.join("|")}"
}

///|
test "every reachable push from inside keeps the lambda proof boxes in the room" {
  let entered = apply_replay(level_lambda_abstraction(), [Right])
  assert_eq(model_player_space(entered), 1)
  let outer = entered.snapshot.spaces[0].boxes
  let queue = [entered]
  let seen = Map([(projection_layout_key(entered), true)])
  let mut index = 0
  let mut player_can_exit = false
  while index < queue.length() {
    let game = queue[index]
    index += 1
    for dir in [Up, Right, Down, Left] {
      let next = update_model(game, dir)
      assert_true(next.snapshot.spaces[0].boxes == outer)
      if model_player_space(next) == 0 {
        player_can_exit = true
      } else {
        let key = projection_layout_key(next)
        if seen.get(key) is None {
          seen[key] = true
          queue.push(next)
        }
      }
    }
  }
  assert_true(player_can_exit)
}
