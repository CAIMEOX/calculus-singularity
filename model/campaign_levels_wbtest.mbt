///|
test "Nested Stack is enclosed and every left doorway remains passable" {
  let level = level_nested_space_stack()
  for index in 1..<level.spaces.length() {
    let room = level.spaces[index]
    guard room.openings.left is Some(door) else {
      fail("missing doorway for room \{index}")
    }
    for y in 0..<room.height {
      for x in 0..<room.width {
        let cell : Position = { x, y, }
        if x == 0 && y == door.offset {
          assert_false(room.boxes.any(box => box.position == cell))
        } else if x == 0 ||
          x == room.width - 1 ||
          y == 0 ||
          y == room.height - 1 {
          assert_true(
            room.boxes.any(box => box.position == cell && box.kind == Wall),
          )
        }
      }
    }
  }
  let solved = apply_replay(level, Array::make(15, Right))
  assert_eq(model_move_count(solved), 15)
  assert_eq(model_player_space(solved), 4)
  assert_true(model_is_solved(solved))
}

///|
test "Cyclic Sandbox can send A through the relocated room-box" {
  let level = level_cyclic_sandbox()
  let keys : Array[Direction] = [
    Down,
    Right,
    Right,
    Up,
    Up,
    Down,
    Down,
    Left,
    Left,
    Up,
    Left,
    Left,
    Right,
    Right,
    Left,
    Down,
    Down,
    Left,
    Left,
    Left,
  ]
  let solved = apply_replay(level, keys)
  assert_eq(model_move_count(solved), keys.length())
  assert_true(model_is_solved(solved))
  guard model_last_move(solved) is Some(trace) else {
    fail("missing final move")
  }
  assert_true(
    trace.boxes.any(box => box.id == "loop_a" && box.travel.crossing is Some(_)),
  )
}
