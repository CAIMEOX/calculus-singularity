///|
const SHARE_LEVEL_VERSION = 3

///|
fn no_space_opening() -> SpaceOpening? {
  None
}

///|
fn share_openings_json(
  openings : SpaceOpenings,
  portal_ids : Map[String, String],
) -> Json {
  let encode = (value : SpaceOpening?) => {
    match value {
      Some(opening) =>
        Json::array([
          Json::number(opening.offset.to_double()),
          Json::string(
            portal_ids.get(opening.viaPortal).unwrap_or(opening.viaPortal),
          ),
        ])
      None => Json::null()
    }
  }
  Json::array([
    encode(openings.top),
    encode(openings.right),
    encode(openings.bottom),
    encode(openings.left),
  ])
}

///|
fn share_opening_from_json(json : Json) -> SpaceOpening?? {
  match json {
    Null => Some(no_space_opening())
    [offset, String(via_portal)] =>
      match share_int(offset) {
        Some(number) if number >= 0 =>
          Some(Some({ offset: number, viaPortal: via_portal, }))
        _ => None
      }
    _ => None
  }
}

///|
fn share_openings_from_json(json : Json) -> SpaceOpenings? {
  match json {
    [top, right, bottom, left] =>
      match
        (
          share_opening_from_json(top),
          share_opening_from_json(right),
          share_opening_from_json(bottom),
          share_opening_from_json(left),
        ) {
        (Some(top), Some(right), Some(bottom), Some(left)) =>
          Some({ top, right, bottom, left, })
        _ => None
      }
    _ => None
  }
}

///|
fn share_formula_json(formula : Formula) -> Json {
  match formula {
    Atom(name) => Json::string(name)
    Neg(inner) => Json::array([Json::number(0.0), share_formula_json(inner)])
    And(left, right) =>
      Json::array([
        Json::number(1.0),
        share_formula_json(left),
        share_formula_json(right),
      ])
    Implication(left, right) =>
      Json::array([
        Json::number(2.0),
        share_formula_json(left),
        share_formula_json(right),
      ])
    Or(left, right) =>
      Json::array([
        Json::number(3.0),
        share_formula_json(left),
        share_formula_json(right),
      ])
  }
}

///|
fn share_formula_from_json(json : Json) -> Formula? {
  match json {
    String(name) => Some(Atom(name))
    [Number(tag, ..), inner] if tag == 0.0 =>
      match share_formula_from_json(inner) {
        Some(formula) => Some(Neg(formula))
        None => None
      }
    [Number(tag, ..), left, right] if tag == 1.0 =>
      match (share_formula_from_json(left), share_formula_from_json(right)) {
        (Some(lhs), Some(rhs)) => Some(And(lhs, rhs))
        _ => None
      }
    [Number(tag, ..), left, right] if tag == 2.0 =>
      match (share_formula_from_json(left), share_formula_from_json(right)) {
        (Some(lhs), Some(rhs)) => Some(Implication(lhs, rhs))
        _ => None
      }
    [Number(tag, ..), left, right] if tag == 3.0 =>
      match (share_formula_from_json(left), share_formula_from_json(right)) {
        (Some(lhs), Some(rhs)) => Some(Or(lhs, rhs))
        _ => None
      }
    _ => None
  }
}

///|
fn share_entity_json(kind : EntityKind) -> Json {
  match kind {
    Wall => Json::number(0.0)
    Token(Pi1) => Json::array([Json::number(1.0), Json::number(0.0)])
    Token(Pi2) => Json::array([Json::number(1.0), Json::number(1.0)])
    Term(formula) =>
      Json::array([Json::number(2.0), share_formula_json(formula)])
    SpaceBox(index) =>
      Json::array([Json::number(3.0), Json::number(index.to_double())])
  }
}

///|
fn share_entity_from_json(json : Json) -> EntityKind? {
  match json {
    Number(tag, ..) if tag == 0.0 => Some(Wall)
    [Number(tag, ..), Number(token, ..)] if tag == 1.0 && token == 0.0 =>
      Some(Token(Pi1))
    [Number(tag, ..), Number(token, ..)] if tag == 1.0 && token == 1.0 =>
      Some(Token(Pi2))
    [Number(tag, ..), formula] if tag == 2.0 =>
      match share_formula_from_json(formula) {
        Some(parsed) => Some(Term(parsed))
        None => None
      }
    [Number(tag, ..), index] if tag == 3.0 =>
      match share_int(index) {
        Some(value) if value >= 0 => Some(SpaceBox(value))
        _ => None
      }
    _ => None
  }
}

///|
fn share_box_json(box : Box) -> Json {
  Json::array([
    Json::number(box.position.x.to_double()),
    Json::number(box.position.y.to_double()),
    share_entity_json(box.kind),
  ])
}

///|
fn share_target_json(target : Target) -> Json {
  Json::array([
    Json::number(target.position.x.to_double()),
    Json::number(target.position.y.to_double()),
    match target.requiredKind {
      Some(kind) => share_entity_json(kind)
      None => Json::null()
    },
  ])
}

///|
fn share_space_json(space : Space, portal_ids : Map[String, String]) -> Json {
  {
    "w": space.width,
    "h": space.height,
    "o": share_openings_json(space.openings, portal_ids),
    "b": space.boxes.map(share_box_json),
    "t": space.targets.map(share_target_json),
  }
}

///|
fn share_level_json(level : Level) -> Json {
  // The compact decoder assigns box and target IDs from their array positions.
  let portal_ids : Map[String, String] = Map([])
  for space_id, space in level.spaces {
    for index, box in space.boxes {
      if box.kind is SpaceBox(_) {
        portal_ids[portal_id(space_id, box.id)] = portal_id(
          space_id,
          "box_\{index}",
        )
      }
    }
  }
  let spaces = level.spaces.map(space => share_space_json(space, portal_ids))
  let abstractions : Array[Json] = []
  if level.abstractions is Some(specs) {
    for spec in specs {
      if level.spaces.get(spec.space) is Some(space) {
        let marker = if spec.parameterBoxId is Some(id) &&
          space.boxes.search_by(box => box.id == id) is Some(index) {
          Json::string("box_\{index}")
        } else {
          Json::null()
        }
        abstractions.push([
          spec.space,
          share_formula_json(spec.parameter),
          marker,
        ])
      }
    }
  }
  {
    "v": SHARE_LEVEL_VERSION,
    "n": level.name,
    "d": level.description,
    "r": level.rootSpace,
    "p": [
      level.playerStartLoc.space,
      level.playerStartLoc.pos.x,
      level.playerStartLoc.pos.y,
    ],
    "s": spaces,
    "a": abstractions,
  }
}

///|
fn share_int(json : Json) -> Int32? {
  match json {
    Number(value, ..) if value == value.to_int().to_double() =>
      Some(value.to_int())
    _ => None
  }
}

///|
fn share_box_from_json(index : Int32, json : Json) -> Box? {
  match json {
    [x, y, kind_json] =>
      match (share_int(x), share_int(y), share_entity_from_json(kind_json)) {
        (Some(px), Some(py), Some(kind)) =>
          Some({ id: "box_\{index}", kind, position: { x: px, y: py, }, })
        _ => None
      }
    _ => None
  }
}

///|
fn share_target_from_json(index : Int32, json : Json) -> Target? {
  match json {
    [x, y, Null] =>
      match (share_int(x), share_int(y)) {
        (Some(px), Some(py)) =>
          Some({
            id: "target_\{index}",
            position: { x: px, y: py, },
            requiredKind: None,
          })
        _ => None
      }
    [x, y, kind_json] =>
      match (share_int(x), share_int(y), share_entity_from_json(kind_json)) {
        (Some(px), Some(py), Some(kind)) =>
          Some({
            id: "target_\{index}",
            position: { x: px, y: py, },
            requiredKind: Some(kind),
          })
        _ => None
      }
    _ => None
  }
}

///|
fn share_boxes_from_json(jsons : Array[Json]) -> Array[Box]? {
  let boxes : Array[Box] = []
  for i in 0..<jsons.length() {
    match share_box_from_json(i, jsons[i]) {
      Some(box) => boxes.push(box)
      None => return None
    }
  }
  Some(boxes)
}

///|
fn share_targets_from_json(jsons : Array[Json]) -> Array[Target]? {
  let targets : Array[Target] = []
  for i in 0..<jsons.length() {
    match share_target_from_json(i, jsons[i]) {
      Some(target) => targets.push(target)
      None => return None
    }
  }
  Some(targets)
}

///|
fn share_space_from_json(json : Json) -> Space? {
  match json {
    {
      "w": width_json,
      "h": height_json,
      "o": openings_json,
      "b": Array(box_jsons),
      "t": Array(target_jsons),
      ..
    } =>
      match
        (
          share_int(width_json),
          share_int(height_json),
          share_openings_from_json(openings_json),
          share_boxes_from_json(box_jsons),
          share_targets_from_json(target_jsons),
        ) {
        (Some(width), Some(height), Some(openings), Some(boxes), Some(targets)) =>
          Some({ width, height, openings, boxes, targets, })
        _ => None
      }
    _ => None
  }
}

///|
fn share_spaces_from_json(jsons : Array[Json]) -> Array[Space]? {
  let spaces : Array[Space] = []
  for i in 0..<jsons.length() {
    match share_space_from_json(jsons[i]) {
      Some(space) => spaces.push(space)
      None => return None
    }
  }
  Some(spaces)
}

///|
fn share_abstractions_from_json(
  json : Json?,
  spaces : Array[Space],
) -> Array[RoomAbstraction]? {
  guard json is Some(json) else { return Some([]) }
  guard json is Array(entries) else { return None }
  let abstractions = []
  for entry in entries {
    guard entry is [space_json, parameter_json, marker] &&
      share_int(space_json) is Some(space) &&
      share_formula_from_json(parameter_json) is Some(parameter) &&
      spaces.get(space) is Some(room) else {
      return None
    }
    let parameter_box = match marker {
      String(id) => Some(id)
      Null => None
      // Older shares stored a goal index in this field.
      Number(_, ..) =>
        room.boxes
        .search_by(box => box.kind == Term(parameter))
        .map(index => room.boxes[index].id)
      _ => return None
    }
    abstractions.push({ space, parameter, parameterBoxId: parameter_box, })
  }
  Some(abstractions)
}

///|
fn share_level_from_json(json : Json) -> Level? {
  guard json is Object(fields) else { return None }
  match json {
    {
      "v": Number(version, ..),
      "n": String(name),
      "d": String(description),
      "r": root_space_json,
      "p": [player_space_json, player_x_json, player_y_json],
      "s": Array(space_jsons),
      ..
    } if version == SHARE_LEVEL_VERSION.to_double() =>
      match
        (
          share_int(root_space_json),
          share_int(player_space_json),
          share_int(player_x_json),
          share_int(player_y_json),
          share_spaces_from_json(space_jsons),
        ) {
        (
          Some(root_space),
          Some(player_space),
          Some(player_x),
          Some(player_y),
          Some(spaces),
        ) => {
          guard share_abstractions_from_json(fields.get("a"), spaces)
            is Some(abstractions) else {
            return None
          }
          Some(
            make_space_level(
              0,
              name,
              description,
              root_space,
              { space: player_space, pos: { x: player_x, y: player_y, }, },
              spaces,
              abstractions?=if abstractions.is_empty() {
                None
              } else {
                Some(abstractions)
              },
            ),
          )
        }
        _ => None
      }
    _ => None
  }
}

///|
pub fn save_shared_level(level : Level) -> String {
  @base64.encode(
    @utf8.encode(share_level_json(level).stringify()),
    padding=false,
  )
  .replace_all(old="+", new="-")
  .replace_all(old="/", new="_")
}

///|
pub fn load_shared_level(data : String) -> Level? {
  share_level_from_json(
    @json.parse(
      @utf8.decode(
        @base64.decode(
          data.replace_all(old="-", new="+").replace_all(old="_", new="/")[:],
        ),
      ),
    ),
  ) catch {
    _ => None
  }
}
