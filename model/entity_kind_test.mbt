///|
using @model {type EntityKind, compose_entities}

///|
test "EntityKind JSON compatibility" {
  let wall_json : Json = "Wall"
  let pi1_json : Json = ["Token", "Pi1"]
  let atom_json : Json = ["Term", ["Atom", "A"]]
  let formula_kind : EntityKind = Term(
    Implication(Atom("A"), And(Atom("B"), Neg(Atom("C")))),
  )

  let wall_kind : EntityKind = @json.from_json(wall_json)
  let pi1_kind : EntityKind = @json.from_json(pi1_json)
  let atom_kind : EntityKind = @json.from_json(atom_json)
  let roundtrip_kind : EntityKind = @json.from_json(formula_kind.to_json())
  let legacy_pi1_rejected = try (@json.from_json("Pi1") : EntityKind) catch {
    _ => true
  } noraise {
    _ => false
  }
  let pi1_kind_value : EntityKind = Token(Pi1)
  let atom_kind_value : EntityKind = Term(Atom("A"))

  assert_true(wall_kind == Wall)
  assert_true(pi1_kind == Token(Pi1))
  assert_true(atom_kind == Term(Atom("A")))
  assert_true(roundtrip_kind == formula_kind)
  @json.json_inspect(pi1_kind_value, content=["Token", "Pi1"])
  @json.json_inspect(atom_kind_value, content=["Term", ["Atom", "A"]])
  assert_true(legacy_pi1_rejected)
}

///|
test "compose_entities keeps formulas and tools distinct" {
  let a : EntityKind = Term(Atom("A"))
  let b : EntityKind = Term(Atom("B"))
  let and_ab : EntityKind = Term(And(Atom("A"), Atom("B")))
  let imp_ab : EntityKind = Term(Implication(Atom("A"), Atom("B")))

  assert_true(compose_entities(Token(Pi1), and_ab) == Some(a))
  assert_true(compose_entities(and_ab, Token(Pi2)) == Some(b))
  assert_true(compose_entities(imp_ab, a) == Some(b))
  assert_true(compose_entities(Wall, a) == None)
}
