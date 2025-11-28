///|
enum ViewMode {
  Menu
  Play
  Edit
} derive(Show, Eq)

///|
pub fn key_to_direction(key : String) -> Direction? {
  match key {
    "ArrowUp" | "w" | "W" => Some(Up)
    "ArrowDown" | "s" | "S" => Some(Down)
    "ArrowLeft" | "a" | "A" => Some(Left)
    "ArrowRight" | "d" | "D" => Some(Right)
    _ => None
  }
}

///|
let levels : Array[Level] = []

///|
fn dispatch(
  model : GameModel,
  setModel : ((GameModel) -> GameModel) -> Unit,
  userInput : String,
) -> Direction? {
  match userInput {
    k if key_to_direction(k) is Some(dir) => Some(dir)
    "z" | "Z" => {
      setModel(undo)
      None
    }
    "r" | "R" => {
      let current_level = levels.search_by(l => l.id == model.snapshot.levelId)
      match current_level {
        None => None
        Some(idx) => {
          setModel(_ => reset_level(levels[idx]))
          None
        }
      }
    }
    _ => None
  }
}