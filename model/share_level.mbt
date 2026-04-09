///|
const SHARE_LEVEL_VERSION = 1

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
fn share_level_json(level : Level) -> Json {
  let boxes = level.boxes.map(share_box_json)
  let targets = level.targets.map(share_target_json)
  {
    "v": SHARE_LEVEL_VERSION,
    "n": level.name,
    "d": level.description,
    "w": level.width,
    "h": level.height,
    "p": [level.playerStart.x, level.playerStart.y],
    "b": boxes,
    "t": targets,
  }
}

///|
fn share_int(json : Json) -> Int? {
  match json {
    Number(value, ..) if value == value.to_int().to_double() =>
      Some(value.to_int())
    _ => None
  }
}

///|
fn share_box_from_json(index : Int, json : Json) -> Box? {
  match json {
    [x, y, kind_json] =>
      match (share_int(x), share_int(y), share_entity_from_json(kind_json)) {
        (Some(px), Some(py), Some(kind)) =>
          Some({ id: "box_\{index}", kind, position: { x: px, y: py } })
        _ => None
      }
    _ => None
  }
}

///|
fn share_target_from_json(index : Int, json : Json) -> Target? {
  match json {
    [x, y, Null] =>
      match (share_int(x), share_int(y)) {
        (Some(px), Some(py)) =>
          Some({
            id: "target_\{index}",
            position: { x: px, y: py },
            requiredKind: None,
          })
        _ => None
      }
    [x, y, kind_json] =>
      match (share_int(x), share_int(y), share_entity_from_json(kind_json)) {
        (Some(px), Some(py), Some(kind)) =>
          Some({
            id: "target_\{index}",
            position: { x: px, y: py },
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
fn share_level_from_json(json : Json) -> Level? {
  match json {
    {
      "v": Number(version, ..),
      "n": String(name),
      "d": String(description),
      "w": width_json,
      "h": height_json,
      "p": [player_x_json, player_y_json],
      "b": Array(box_jsons),
      "t": Array(target_jsons),
      ..
    } if version == SHARE_LEVEL_VERSION.to_double() =>
      match
        (
          share_int(width_json),
          share_int(height_json),
          share_int(player_x_json),
          share_int(player_y_json),
          share_boxes_from_json(box_jsons),
          share_targets_from_json(target_jsons),
        ) {
        (
          Some(width),
          Some(height),
          Some(player_x),
          Some(player_y),
          Some(boxes),
          Some(targets),
        ) =>
          Some({
            id: 0,
            name,
            description,
            width,
            height,
            playerStart: { x: player_x, y: player_y },
            boxes,
            targets,
          })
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
