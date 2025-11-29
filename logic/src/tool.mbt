///|
pub(all) enum Tool {
  WallTool = 0
  Player
  Target
  Box
  Eraser
} derive(Eq)

///|
pub fn kind_name(kind : Kind) -> String {
  match kind {
    Kind::Atom(a) => a
    _ => ""
  }
}

///|
pub fn kind_left(kind : Kind) -> Kind {
  match kind {
    Implication(l, _) => l
    And(l, _) => l
    x => x
  }
}

///|
pub fn kind_right(kind : Kind) -> Kind {
  match kind {
    Implication(_, r) => r
    And(_, r) => r
    x => x
  }
}

///|
pub fn kind_inner(kind : Kind) -> Kind {
  match kind {
    Neg(k) => k
    x => x
  }
}

///|
pub fn list_to_array(lst : List[Direction]) -> Array[Direction] {
  lst.to_array()
}

///|
pub fn rev_backup(model : GameModel) -> Array[Backup] {
  model.backups.to_array().rev()
}

///|
pub fn index_history(model : GameModel, index : Int) -> GameModel {
  let snapshot = model.history.unsafe_nth(model.history.length() - index - 1)
  {
    snapshot: { ..snapshot, inputHistory: empty() },
    history: empty(),
    backups: empty(),
  }
}
