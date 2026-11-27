///|
using @model {
  type Level,
  load_shared_level,
  make_space_level,
  opening,
  save_shared_level,
}

///|
fn strip_level_ids(level : Level) -> Level {
  {
    ..level,
    id: 0,
    boxes: level.boxes.map(box => { ..box, id: "", }),
    targets: level.targets.map(target => { ..target, id: "", }),
    spaces: level.spaces.map(space => {
      ..space,
      boxes: space.boxes.map(box => { ..box, id: "", }),
      targets: space.targets.map(target => { ..target, id: "", }),
    }),
  }
}

///|
test "shared level codec round-trips a compact draft" {
  let original = make_space_level(
    42,
    "Share Me",
    "Compact URL",
    0,
    { space: 0, pos: { x: 1, y: 2, }, },
    [
      {
        width: 6,
        height: 5,
        openings: {
          top: None,
          right: Some(opening(2, "0:s")),
          bottom: None,
          left: None,
        },
        boxes: [
          { id: "a", position: { x: 0, y: 0, }, kind: Wall, },
          { id: "b", position: { x: 2, y: 1, }, kind: Token(Pi1), },
          { id: "s", position: { x: 1, y: 3, }, kind: SpaceBox(1), },
          {
            id: "c",
            position: { x: 4, y: 3, },
            kind: Term(
              Implication(
                Atom("A"),
                Or(And(Atom("B"), Neg(Atom("C"))), Atom("D")),
              ),
            ),
          },
        ],
        targets: [
          {
            id: "t0",
            position: { x: 5, y: 4, },
            requiredKind: Some(Term(Or(And(Atom("A"), Atom("B")), Atom("C")))),
          },
          { id: "t1", position: { x: 3, y: 0, }, requiredKind: None, },
        ],
      },
      {
        width: 4,
        height: 4,
        openings: {
          top: None,
          right: None,
          bottom: None,
          left: Some(opening(2, "0:s")),
        },
        boxes: [{ id: "inner", position: { x: 1, y: 1, }, kind: Token(Pi2), }],
        targets: [
          { id: "inner_target", position: { x: 2, y: 2, }, requiredKind: None, },
        ],
      },
    ],
  )

  let encoded = save_shared_level(original)
  assert_false(encoded.contains("+"))
  assert_false(encoded.contains("/"))
  let decoded = load_shared_level(encoded).unwrap()
  let via = "0:\{decoded.spaces[0].boxes[2].id}"
  let root = original.spaces[0]
  let inner = original.spaces[1]
  let expected = {
    ..original,
    spaces: [
      { ..root, openings: { ..root.openings, right: Some(opening(2, via)), }, },
      { ..inner, openings: { ..inner.openings, left: Some(opening(2, via)), }, },
    ],
  }
  assert_true(strip_level_ids(decoded) == strip_level_ids(expected))
}

///|
test "shared level codec rejects malformed payload" {
  assert_true(load_shared_level("not-a-share-payload") == None)
}
