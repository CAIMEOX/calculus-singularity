///|
const SAVED_LEVELS_STORAGE_KEY = "singularity.saved-levels.v2"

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
fn persist_saved_levels(levels : Array[Level]) -> @rabbita.Cmd {
  @cmd.custom_cmd(_ => {
    js_storage_set(SAVED_LEVELS_STORAGE_KEY, levels.to_json().stringify())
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
