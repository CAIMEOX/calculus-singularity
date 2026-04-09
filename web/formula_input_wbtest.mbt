///|
test "parse_formula_text supports ascii syntax" {
  let parsed = parse_formula_text("A -> B & !C")
  assert_true(
    parsed == Some(Implication(Atom("A"), And(Atom("B"), Neg(Atom("C"))))),
  )
}

///|
test "parse_formula_text supports disjunction precedence" {
  let parsed = parse_formula_text("A | B & !C -> D")
  assert_true(
    parsed ==
    Some(Implication(Or(Atom("A"), And(Atom("B"), Neg(Atom("C")))), Atom("D"))),
  )
}

///|
test "parse_formula_text rejects incomplete input" {
  assert_true(parse_formula_text("A ->") == None)
  assert_true(parse_formula_text("A |") == None)
  assert_true(parse_formula_text("!(A & )") == None)
}
