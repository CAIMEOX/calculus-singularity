///|
const SAVED_LEVELS_STORAGE_KEY = "singularity.saved-levels.v2"

///|
const COMPLETED_LEVELS_STORAGE_KEY = "singularity.completed-levels.v1"

///|
fn parse_saved_levels(data : String) -> Array[Level] {
  @json.from_json(@json.parse(data)) catch {
    _ => []
  }
}

///|
fn load_saved_levels() -> Array[Level] {
  parse_saved_levels(js_storage_get(SAVED_LEVELS_STORAGE_KEY))
}

///|
fn parse_completed_level_ids(data : String) -> Array[Int] {
  @json.from_json(@json.parse(data)) catch {
    _ => []
  }
}

///|
fn load_completed_levels() -> Map[Int, Bool] {
  let mut solved : Map[Int, Bool] = {}
  for
    level_id in parse_completed_level_ids(
      js_storage_get(COMPLETED_LEVELS_STORAGE_KEY),
    ) {
    solved = solved..set(level_id, true)
  }
  solved
}

///|
fn persist_saved_levels(levels : Array[Level]) -> @rabbita.Cmd {
  @cmd.custom_cmd(_ => {
    js_storage_set(SAVED_LEVELS_STORAGE_KEY, levels.to_json().stringify())
  })
}

///|
fn persist_completed_levels(solved_levels : Map[Int, Bool]) -> @rabbita.Cmd {
  let level_ids : Array[Int] = []
  for level_id, _ in solved_levels {
    level_ids.push(level_id)
  }
  @cmd.custom_cmd(_ => {
    js_storage_set(
      COMPLETED_LEVELS_STORAGE_KEY,
      level_ids.to_json().stringify(),
    )
  })
}

///|
#cfg(target="js")
extern "js" fn js_storage_get(key : String) -> String =
  #| (key) => {
  #|   try {
  #|     if (!globalThis.localStorage) {
  #|       return "[]";
  #|     }
  #|     return globalThis.localStorage.getItem(key) ?? "[]";
  #|   } catch (_) {
  #|     return "[]";
  #|   }
  #| }

///|
#cfg(target="js")
extern "js" fn js_storage_set(key : String, value : String) =
  #| (key, value) => {
  #|   try {
  #|     if (globalThis.localStorage) {
  #|       globalThis.localStorage.setItem(key, value);
  #|     }
  #|   } catch (_) {}
  #| }
