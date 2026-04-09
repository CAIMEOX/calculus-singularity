///|
using @model {type Level, load_shared_level, save_shared_level}

///|
fn strip_level_ids(level : Level) -> Level {
  {
    ..level,
    id: 0,
    boxes: level.boxes.map(box => { ..box, id: "" }),
    targets: level.targets.map(target => { ..target, id: "" }),
  }
}

///|
test "shared level codec round-trips a compact draft" {
  let original : Level = {
    id: 42,
    name: "Share Me",
    description: "Compact URL",
    width: 6,
    height: 5,
    playerStart: { x: 1, y: 2 },
    boxes: [
      { id: "a", position: { x: 0, y: 0 }, kind: Wall },
      { id: "b", position: { x: 2, y: 1 }, kind: Token(Pi1) },
      {
        id: "c",
        position: { x: 4, y: 3 },
        kind: Term(
          Implication(Atom("A"), Or(And(Atom("B"), Neg(Atom("C"))), Atom("D"))),
        ),
      },
    ],
    targets: [
      {
        id: "t0",
        position: { x: 5, y: 4 },
        requiredKind: Some(Term(Or(And(Atom("A"), Atom("B")), Atom("C")))),
      },
      { id: "t1", position: { x: 3, y: 0 }, requiredKind: None },
    ],
  }

  let encoded = save_shared_level(original)
  assert_false(encoded.contains("+"))
  assert_false(encoded.contains("/"))
  let decoded = load_shared_level(encoded)
  assert_true(decoded is Some(_))
  assert_true(strip_level_ids(decoded.unwrap()) == strip_level_ids(original))
}

///|
test "shared level codec rejects malformed payload" {
  assert_true(load_shared_level("not-a-share-payload") == None)
}
