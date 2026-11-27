///|
/// The parameter type and the starting parameter box of a room.
#derive(Eq, ToJson, @json.FromJson)
pub(all) struct RoomAbstraction {
  space : Int32
  parameter : Formula
  parameterBoxId : String?
}

///|
pub fn Level::room_abstraction(
  level : Level,
  space_id : Int32,
) -> RoomAbstraction? {
  guard level.abstractions is Some(abstractions) &&
    abstractions.search_by(abstraction => abstraction.space == space_id)
    is Some(index) else {
    return None
  }
  Some(abstractions[index])
}

///|
fn SpaceSnapshot::abstraction_result(space : SpaceSnapshot) -> Formula? {
  let mut result : Formula? = None
  for box in space.boxes {
    match box.kind {
      Wall => ()
      Term(formula) if result is None => result = Some(formula)
      _ => return None
    }
  }
  result
}

///|
/// Returns the parameter type and the result once a single formula remains.
pub fn model_space_abstraction(
  model : GameModel,
  space_id : Int32,
) -> (Formula, Formula?)? {
  guard model.snapshot.spaces.get(space_id) is Some(space) &&
    space.abstraction is Some(abstraction) else {
    return None
  }
  Some((abstraction.parameter, space.abstraction_result()))
}

///|
pub fn model_parameter_box(model : GameModel, space_id : Int32) -> String? {
  guard model.snapshot.spaces.get(space_id)
    is Some({ abstraction: Some(abstraction), .. }) else {
    return None
  }
  abstraction.parameterBoxId
}

///|
fn abstraction_application_kind(
  snapshot : Snapshot,
  argument : EntityKind,
  child_space : Int32,
  dir : Direction,
) -> EntityKind? {
  guard argument is Term(actual) &&
    snapshot.spaces.get(child_space) is Some(space) &&
    space.abstraction is Some(abstraction) &&
    actual == abstraction.parameter &&
    entry_position_for_space(snapshot, child_space, dir) is None else {
    return None
  }
  space.abstraction_result().map(result => Term(result))
}
