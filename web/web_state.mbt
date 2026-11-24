///|
using @model {
  type Box,
  type Dim,
  type EntityKind,
  type Formula,
  type GameModel,
  type Level,
  type Position,
  type Space,
  type SpaceOpening,
  type SpaceSide,
  type Target,
  type Tool,
  backup_height,
  backup_move_count,
  backup_timestamp,
  backup_width,
  apply_replay,
  create_backup,
  get_levels,
  index_history,
  jump_to_history,
  key_control_action,
  key_to_direction,
  load_level,
  load_replay,
  load_shared_level,
  model_to_level,
  opening,
  model_boxes,
  model_box_space,
  model_height,
  model_input_history,
  model_is_solved,
  model_level_id,
  model_move_count,
  model_parent_space,
  model_player,
  model_player_host_position,
  model_player_nesting_depth,
  model_player_space,
  model_space,
  model_space_view,
  model_space_player,
  model_targets,
  model_width,
  reset_level,
  rev_backup,
  restore_backup,
  save_level,
  save_replay,
  save_shared_level,
  undo,
  update_model,
}

///|
#derive(Eq)
priv enum AppViewMode {
  Menu
  Play
  Edit
}

///|
priv enum NoticeTone {
  Success
  Error
}

///|
priv struct Notice {
  id : Int32
  tone : NoticeTone
  text : String
}

///|
#derive(Eq)
priv enum EditorBuilder {
  AtomBuilder
  Pi1Builder
  Pi2Builder
  SpaceBuilder
  AndBuilder
  OrBuilder
  ImplBuilder
  NegBuilder
}

///|
priv struct EditorModel {
  level : Level
  history : @list.List[Level]
  activeSpace : Int32
  tool : Tool
  builder : EditorBuilder
  atomName : String
  spaceIndexText : String
  formulaText : String
}

///|
priv struct ViewportSize {
  width : Int32
  height : Int32
}

///|
priv struct AppModel {
  viewMode : AppViewMode
  currentRoutePath : String
  currentRouteUrl : String
  currentUrl : @url.Url?
  gameModel : GameModel
  editor : EditorModel
  customLevels : Array[Level]
  shareCode : String?
  boardMotion : BoardMotion?
  spaceTransition : SpaceTransition?
  viewport : ViewportSize
  hoveredBoxId : String?
  showBackups : Bool
  showHelp : Bool
  showLevelComplete : Bool
  darkMode : Bool
  solvedLevels : Map[Int32, Bool]
  historyIndex : Int32?
  isPlaying : Bool
  nextNoticeId : Int32
  notice : Notice?
  lastHandledKey : String?
  lastHandledKeyAt : Int32
}

///|
impl Eq for AppModel with fn equal(self, other) {
  // Updates produce a new record and can share large game histories.
  physical_equal(self, other)
}

///|
#derive(Eq)
priv enum PlayLayoutMode {
  Wide
  Compact
}

///|
priv struct BoardFit {
  width : Int32
  height : Int32
}

///|
priv struct PlayLayout {
  mode : PlayLayoutMode
  boardFit : BoardFit
  boardWidthBudget : Int32
  boardHeightBudget : Int32
  hudWidth : Int32
  compactHudHeight : Int32
  replayHeight : Int32
  shortHeight : Bool
}

///|
priv struct PlayViewData {
  displayModel : GameModel
  currentStep : Int32
  totalSteps : Int32
  isHistoryView : Bool
  layout : PlayLayout
}

///|
priv enum AppMsg {
  RouteChanged(@url.Url)
  OpenMenu
  OpenEditor
  OpenEditorFromPlay
  ReturnFromEditor
  ToggleDarkMode
  DismissNotice(Int32)
  SetHoveredBox(String?)
  ViewportChanged(ViewportSize)
  KeyDown(@common.Keyboard)
  CreateBackup
  RestoreBackup(Int32)
  OpenBackups
  CloseBackups
  OpenHelp
  CloseHelp
  CloseLevelComplete
  AdvanceToNextLevel
  UndoMove
  ResetLevelMsg
  ExportReplay
  ImportReplay
  ReplayImportLoaded(String)
  ReplayImportFailed(String)
  ReplayToStart
  ReplaySeek(String)
  ReplayStepPrev
  ReplayStepNext
  ReplayToLive
  ToggleReplay
  ReplayTick
  AnimationFrame(Double)
  RestoreHistory
  EditorSetName(String)
  EditorSetDescription(String)
  EditorResize(Dim, String)
  EditorInsert(Dim, Int32)
  EditorDelete(Dim)
  EditorSetTool(Tool)
  EditorSelectSpace(Int32)
  EditorAddSpace
  EditorSetOpeningOffset(SpaceSide, String)
  EditorSetOpeningPortal(SpaceSide, String)
  EditorSetBuilder(String)
  EditorSetAtomName(String)
  EditorSetSpaceIndex(String)
  EditorSetFormulaText(String)
  EditorApplyCell(Position)
  EditorUndo
  EditorPlayLevel
  ShareEditorLevel
  ShareLinkCopied
  ShareLinkCopyFailed(String)
  SaveEditorLevel
  DeleteCustomLevel(Int32)
  EditorExportLevel
  EditorImportLevel
  EditorImportLoaded(String)
  EditorImportFailed(String)
}

///|
fn initial_editor_model() -> EditorModel {
  {
    level: Level::new_level(),
    history: List([]),
    activeSpace: 0,
    tool: WallTool,
    builder: AtomBuilder,
    atomName: "A",
    spaceIndexText: "0",
    formulaText: "A & B",
  }
}

///|
fn initial_app_model() -> AppModel {
  let levels = get_levels()
  let first_level = levels[0]
  {
    viewMode: Menu,
    currentRoutePath: "/",
    currentRouteUrl: "/",
    currentUrl: None,
    gameModel: reset_level(first_level),
    editor: initial_editor_model(),
    customLevels: load_saved_levels(),
    shareCode: None,
    boardMotion: None,
    spaceTransition: None,
    viewport: initial_viewport(),
    hoveredBoxId: None,
    showBackups: false,
    showHelp: false,
    showLevelComplete: false,
    darkMode: false,
    solvedLevels: load_completed_levels(),
    historyIndex: None,
    isPlaying: false,
    nextNoticeId: 0,
    notice: None,
    lastHandledKey: None,
    lastHandledKeyAt: 0,
  }
}

///|
priv enum AppRoute {
  MenuRoute
  EditorRoute
  EditorCustomRoute(Int32)
  BuiltinLevelRoute(Int32)
  CustomLevelRoute(Int32)
  UnknownRoute
}

///|
fn fit_board(
  board_width : Int32,
  board_height : Int32,
  max_width : Int32,
  max_height : Int32,
) -> BoardFit {
  let safe_width = @cmp.maximum(max_width, 1)
  let safe_height = @cmp.maximum(max_height, 1)
  let width_from_height = safe_height * board_width / board_height
  if width_from_height <= safe_width {
    { width: width_from_height, height: safe_height, }
  } else {
    { width: safe_width, height: safe_width * board_height / board_width, }
  }
}

///|
fn derive_play_layout(model : AppModel, board : GameModel) -> PlayLayout {
  let viewport = model.viewport
  let is_wide = viewport.width >= 1240 && viewport.height >= 760
  let short_height = viewport.height < 840
  let hud_width = if viewport.width >= 1500 { 332 } else { 304 }
  let compact_hud_height = if viewport.height < 760 { 172 } else { 196 }
  let replay_height = if short_height {
    if is_wide {
      178
    } else {
      164
    }
  } else if is_wide {
    208
  } else {
    188
  }
  let chrome_x = if viewport.width >= 1024 {
    72
  } else if viewport.width >= 768 {
    52
  } else {
    28
  }
  let chrome_y = if viewport.width >= 1024 {
    56
  } else if viewport.width >= 768 {
    42
  } else {
    26
  }
  let panel_x = if viewport.width >= 1280 {
    66
  } else if viewport.width >= 768 {
    52
  } else {
    28
  }
  let header_height = if is_wide {
    if short_height {
      178
    } else {
      206
    }
  } else if viewport.width >= 768 {
    160
  } else {
    144
  }
  let notice_height = match model.notice {
    Some(_) => if viewport.width >= 768 { 80 } else { 96 }
    None => 0
  }
  let section_gap = if is_wide { 24 } else { 18 }
  let stage_padding = if is_wide {
    40
  } else if viewport.width >= 768 {
    30
  } else {
    22
  }
  let stage_header_height = if short_height {
    if is_wide {
      54
    } else {
      46
    }
  } else if is_wide {
    72
  } else {
    56
  }
  let frame_padding = if viewport.width >= 768 { 56 } else { 40 }
  let main_width = @cmp.minimum(viewport.width - chrome_x, 1520)
  let main_height = viewport.height - chrome_y
  let body_height = @cmp.maximum(
    main_height - header_height - notice_height - section_gap,
    260,
  )
  let stage_column_width = if is_wide {
    main_width - panel_x - hud_width - section_gap
  } else {
    main_width - panel_x
  }
  let stage_height = if is_wide {
    body_height
  } else {
    body_height - compact_hud_height - section_gap
  }
  let board_width_budget = stage_column_width - stage_padding - frame_padding
  let board_height_budget = stage_height -
    stage_padding -
    frame_padding -
    stage_header_height -
    replay_height -
    section_gap
  {
    mode: if is_wide {
      Wide
    } else {
      Compact
    },
    boardFit: fit_board(
      model_width(board),
      model_height(board),
      board_width_budget,
      board_height_budget,
    ),
    boardWidthBudget: board_width_budget,
    boardHeightBudget: board_height_budget,
    hudWidth: hud_width,
    compactHudHeight: compact_hud_height,
    replayHeight: replay_height,
    shortHeight: short_height,
  }
}

///|
fn derive_play_view(model : AppModel) -> PlayViewData {
  let total_steps = live_move_count(model)
  let current_step = current_display_step(model)
  let is_history_view = current_step < total_steps
  let display_model = display_game(model)
  {
    displayModel: display_model,
    currentStep: current_step,
    totalSteps: total_steps,
    isHistoryView: is_history_view,
    layout: derive_play_layout(model, display_model),
  }
}

///|
fn board_fit_for_layout(layout : PlayLayout, game : GameModel) -> BoardFit {
  fit_board(
    model_width(game),
    model_height(game),
    layout.boardWidthBudget,
    layout.boardHeightBudget,
  )
}

///|
fn derive_editor_board_fit(model : AppModel) -> BoardFit {
  let viewport = model.viewport
  let space = editor_space(model.editor)
  let is_wide = viewport.width >= 1280
  let chrome_x = if viewport.width >= 1024 {
    72
  } else if viewport.width >= 768 {
    52
  } else {
    28
  }
  let main_width = @cmp.minimum(viewport.width - chrome_x, 1520)
  let board_column_width = if is_wide {
    main_width - 320 - 20
  } else {
    main_width
  }
  let horizontal_budget_padding = if viewport.width >= 768 { 120 } else { 64 }
  let width_cap = if is_wide {
    820
  } else if viewport.width >= 1024 {
    760
  } else if viewport.width >= 768 {
    680
  } else {
    560
  }
  let board_width_budget = @cmp.minimum(
    @cmp.maximum(board_column_width - horizontal_budget_padding, 240),
    width_cap,
  )
  let vertical_reserved = if viewport.width >= 1024 {
    320
  } else if viewport.width >= 768 {
    286
  } else {
    244
  }
  let height_cap = if viewport.height >= 920 {
    620
  } else if viewport.height >= 780 {
    560
  } else {
    480
  }
  let board_height_budget = @cmp.minimum(
    @cmp.maximum(viewport.height - vertical_reserved, 260),
    height_cap,
  )
  fit_board(space.width, space.height, board_width_budget, board_height_budget)
}

///|
fn find_level(level_id : Int32) -> Level? {
  let levels = get_levels()
  match levels.search_by(level => level.id == level_id) {
    Some(index) => Some(levels[index])
    None => None
  }
}

///|
fn route_path_from_url(url : @url.Url) -> String {
  if url.path == "" {
    "/"
  } else {
    "/\{url.path}"
  }
}

///|
fn internal_route_url(url : @url.Url) -> String {
  let query = match url.query {
    Some(value) => "?\{value}"
    None => ""
  }
  let fragment = match url.fragment {
    Some(value) => "#\{value}"
    None => ""
  }
  "\{route_path_from_url(url)}\{query}\{fragment}"
}

///|
fn route_path_from_internal_url(route_url : String) -> String {
  let path_with_query = match route_url.split("#").collect() {
    [path, ..] => path
    _ => "/"
  }
  match path_with_query.split("?").collect() {
    [path, ..] => path.to_owned()
    _ => "/"
  }
}

///|
fn share_route_url(code : String) -> String {
  "/#share=\{code}"
}

///|
fn share_code_from_fragment(fragment : String?) -> String? {
  match fragment {
    Some(text) =>
      match text.split("=").collect() {
        ["share", code] if !code.is_empty() => Some(code.to_owned())
        _ => None
      }
    None => None
  }
}

///|
fn normalize_shared_level(level : Level) -> Level {
  { ..level, id: now_millis(), }
}

///|
fn shared_level_from_url(url : @url.Url) -> (String, Level)? {
  match share_code_from_fragment(url.fragment) {
    Some(code) =>
      match load_shared_level(code) {
        Some(level) => Some((code, normalize_shared_level(level)))
        None => None
      }
    None => None
  }
}

///|
fn parse_route_level_id(raw_id : StringView) -> Int32? {
  try @string.parse_int(raw_id, radix=10) catch {
    _ => None
  } noraise {
    id => Some(id)
  }
}

///|
fn parse_route(path : String) -> AppRoute {
  match path.split("/").collect() {
    [""] | ["", ""] => MenuRoute
    ["", "editor"] => EditorRoute
    ["", "editor", raw_id] =>
      match parse_route_level_id(raw_id) {
        Some(id) => EditorCustomRoute(id)
        None => UnknownRoute
      }
    ["", "level", raw_id] =>
      match parse_route_level_id(raw_id) {
        Some(id) => BuiltinLevelRoute(id)
        None => UnknownRoute
      }
    ["", "custom", raw_id] =>
      match parse_route_level_id(raw_id) {
        Some(id) => CustomLevelRoute(id)
        None => UnknownRoute
      }
    _ => UnknownRoute
  }
}

///|
fn is_builtin_level(level_id : Int32) -> Bool {
  find_level(level_id) is Some(_)
}

///|
fn next_campaign_level(model : AppModel) -> Level? {
  let mut found_current = false
  for level in get_levels() {
    if found_current {
      return Some(level)
    }
    if level.id == model_level_id(model.gameModel) {
      found_current = true
    }
  }
  None
}

///|
fn desired_route_path(model : AppModel) -> String {
  match model.viewMode {
    Menu => "/"
    Edit =>
      match model.shareCode {
        Some(code) => share_route_url(code)
        None =>
          match find_custom_level(model.customLevels, model.editor.level.id) {
            Some(_) => "/editor/\{model.editor.level.id}"
            None => "/editor"
          }
      }
    Play => {
      let level_id = model_level_id(model.gameModel)
      if is_builtin_level(level_id) {
        "/level/\{level_id}"
      } else if level_id == model.editor.level.id {
        match model.shareCode {
          Some(code) => share_route_url(code)
          None =>
            match parse_route(model.currentRoutePath) {
              EditorRoute | EditorCustomRoute(_) => model.currentRoutePath
              _ =>
                match find_custom_level(model.customLevels, level_id) {
                  Some(_) => "/custom/\{level_id}"
                  None => "/editor"
                }
            }
        }
      } else {
        "/custom/\{level_id}"
      }
    }
  }
}

///|
fn route_model(model : AppModel, url : @url.Url) -> AppModel {
  let path = route_path_from_url(url)
  let base = clear_notice({
    ..model,
    currentRoutePath: path,
    currentRouteUrl: internal_route_url(url),
    currentUrl: Some(url),
    shareCode: None,
    hoveredBoxId: None,
    showBackups: false,
    showHelp: false,
    showLevelComplete: false,
    historyIndex: None,
    isPlaying: false,
  })
  match shared_level_from_url(url) {
    Some((code, level)) =>
      return {
        ..set_editor_level(base, level),
        viewMode: Edit,
        shareCode: Some(code),
      }
    None => ()
  }
  match parse_route(path) {
    MenuRoute => { ..base, viewMode: Menu, }
    EditorRoute => { ..base, viewMode: Edit, }
    EditorCustomRoute(level_id) =>
      match find_custom_level(base.customLevels, level_id) {
        Some(level) => { ..set_editor_level(base, level), viewMode: Edit, }
        None => { ..base, viewMode: Edit, }
      }
    BuiltinLevelRoute(level_id) =>
      match find_level(level_id) {
        Some(level) =>
          { ..with_live_game(base, reset_level(level)), viewMode: Play, }
        None => { ..base, viewMode: Menu, }
      }
    CustomLevelRoute(level_id) =>
      match find_custom_level(base.customLevels, level_id) {
        Some(level) => {
          let next = set_editor_level(base, level)
          { ..with_live_game(next, reset_level(level)), viewMode: Play, }
        }
        None => { ..base, viewMode: Menu, }
      }
    UnknownRoute => { ..base, viewMode: Menu, }
  }
}

///|
fn current_level_name(model : AppModel) -> String {
  let level_id = model_level_id(model.gameModel)
  match find_level(level_id) {
    Some(level) => level.name
    None => model.editor.level.name
  }
}

///|
fn current_level_description(model : AppModel) -> String {
  let level_id = model_level_id(model.gameModel)
  match find_level(level_id) {
    Some(level) => level.description
    None => model.editor.level.description
  }
}

///|
fn current_display_step(model : AppModel) -> Int32 {
  let total_steps = live_move_count(model)
  match model.historyIndex {
    Some(step) if step >= 0 && step < total_steps => step
    _ => total_steps
  }
}

///|
fn display_game(model : AppModel) -> GameModel {
  let total_steps = live_move_count(model)
  match model.historyIndex {
    Some(step) if step >= 0 && step < total_steps =>
      index_history(model.gameModel, step)
    _ => model.gameModel
  }
}

///|
fn live_move_count(model : AppModel) -> Int32 {
  model_move_count(model.gameModel)
}

///|
fn with_game(model : AppModel, next_game : GameModel) -> AppModel {
  let next_level_id = model_level_id(next_game)
  let level_changed = next_level_id != model_level_id(model.gameModel)
  let solved_levels = if model_is_solved(next_game) &&
    is_builtin_level(next_level_id) &&
    !model.solvedLevels.contains(next_level_id) {
    model.solvedLevels.copy()..set(next_level_id, true)
  } else {
    model.solvedLevels
  }
  {
    ..model,
    gameModel: next_game,
    solvedLevels: solved_levels,
    historyIndex: if level_changed {
      None
    } else {
      model.historyIndex
    },
    isPlaying: if level_changed {
      false
    } else {
      model.isPlaying
    },
    showLevelComplete: if level_changed || !model_is_solved(next_game) {
      false
    } else {
      model.showLevelComplete
    },
    showBackups: if level_changed {
      false
    } else {
      model.showBackups
    },
  }
}

///|
fn with_live_game(model : AppModel, next_game : GameModel) -> AppModel {
  { ..with_game(model, next_game), historyIndex: None, isPlaying: false, }
}

///|
fn replay_step_prev(model : AppModel) -> AppModel {
  let max_steps = live_move_count(model)
  match model.historyIndex {
    Some(step) if step > 0 =>
      { ..model, historyIndex: Some(step - 1), isPlaying: false, }
    Some(_) => { ..model, historyIndex: Some(0), isPlaying: false, }
    None if max_steps > 0 =>
      { ..model, historyIndex: Some(max_steps - 1), isPlaying: false, }
    None => model
  }
}

///|
fn replay_step_next(model : AppModel) -> AppModel {
  let max_steps = live_move_count(model)
  match model.historyIndex {
    Some(step) if step + 1 < max_steps =>
      { ..model, historyIndex: Some(step + 1), isPlaying: false, }
    Some(_) => { ..model, historyIndex: None, isPlaying: false, }
    None => model
  }
}

///|
fn replay_seek(model : AppModel, value : String) -> AppModel {
  let total_steps = live_move_count(model)
  let step = parse_int_or(value, current_display_step(model))
  if step >= total_steps {
    { ..model, historyIndex: None, isPlaying: false, }
  } else if step <= 0 {
    { ..model, historyIndex: Some(0), isPlaying: false, }
  } else {
    { ..model, historyIndex: Some(step), isPlaying: false, }
  }
}

///|
fn current_or_editor_level(model : AppModel) -> Level {
  let level_id = model_level_id(model.gameModel)
  match find_level(level_id) {
    Some(level) => level
    None => model.editor.level
  }
}

///|
fn clamp_editor_space_index(level : Level, index : Int32) -> Int32 {
  let space_count = Level::space_count(level)
  if space_count <= 0 {
    0
  } else {
    @cmp.maximum(0, @cmp.minimum(space_count - 1, index))
  }
}

///|
fn editor_space_id(editor : EditorModel) -> Int32 {
  clamp_editor_space_index(editor.level, editor.activeSpace)
}

///|
fn editor_space(editor : EditorModel) -> Space {
  editor.level.spaces[editor_space_id(editor)]
}

///|
fn builder_supports_formula_input(builder : EditorBuilder) -> Bool {
  match builder {
    AndBuilder | OrBuilder | ImplBuilder | NegBuilder => true
    _ => false
  }
}

///|
fn builder_supports_space_input(builder : EditorBuilder) -> Bool {
  match builder {
    SpaceBuilder => true
    _ => false
  }
}

///|
fn default_formula_text(builder : EditorBuilder) -> String {
  match builder {
    OrBuilder => "A | B"
    ImplBuilder => "A -> B"
    NegBuilder => "!A"
    _ => "A & B"
  }
}

///|
fn skip_formula_spaces(chars : Array[Char], start : Int32) -> Int32 {
  let mut index = start
  while index < chars.length() {
    match chars[index] {
      ' ' | '\n' | '\t' | '\r' => index += 1
      _ => break
    }
  }
  index
}

///|
fn is_formula_ident_start(char : Char) -> Bool {
  let code = char.to_int()
  (code >= 'A'.to_int() && code <= 'Z'.to_int()) ||
  (code >= 'a'.to_int() && code <= 'z'.to_int()) ||
  char == '?'
}

///|
fn is_formula_ident_continue(char : Char) -> Bool {
  let code = char.to_int()
  is_formula_ident_start(char) ||
  (code >= '0'.to_int() && code <= '9'.to_int()) ||
  char == '_'
}

///|
fn collect_formula_ident(chars : Array[Char], start : Int32) -> (String, Int32) {
  let letters : Array[Char] = []
  let mut next = start
  while next < chars.length() && is_formula_ident_continue(chars[next]) {
    letters.push(chars[next])
    next += 1
  }
  (String::from_iter(letters.iter()), next)
}

///|
fn parse_formula_primary(
  chars : Array[Char],
  start : Int32,
) -> (Formula?, Int32) {
  let index = skip_formula_spaces(chars, start)
  guard index < chars.length() else { return (None, start) }
  match chars[index] {
    '(' => {
      let (inner, next) = parse_formula_implication(chars, index + 1)
      guard inner is Some(formula) else { return (None, start) }
      let close_index = skip_formula_spaces(chars, next)
      guard close_index < chars.length() && chars[close_index] == ')' else {
        return (None, start)
      }
      (Some(formula), close_index + 1)
    }
    '!' | '¬' => {
      let (inner, next) = parse_formula_primary(chars, index + 1)
      match inner {
        Some(formula) => (Some(Neg(formula)), next)
        None => (None, start)
      }
    }
    char if is_formula_ident_start(char) => {
      let (name, next) = collect_formula_ident(chars, index)
      (Some(Atom(name)), next)
    }
    _ => (None, start)
  }
}

///|
fn parse_formula_and_tail(
  chars : Array[Char],
  left : Formula,
  next : Int32,
  start : Int32,
) -> (Formula?, Int32) {
  let operator_index = skip_formula_spaces(chars, next)
  if operator_index < chars.length() &&
    (chars[operator_index] == '&' || chars[operator_index] == '∧') {
    let (right, right_next) = parse_formula_primary(chars, operator_index + 1)
    match right {
      Some(formula) =>
        parse_formula_and_tail(chars, And(left, formula), right_next, start)
      None => (None, start)
    }
  } else {
    (Some(left), next)
  }
}

///|
fn parse_formula_and(chars : Array[Char], start : Int32) -> (Formula?, Int32) {
  let (initial, next) = parse_formula_primary(chars, start)
  match initial {
    Some(left) => parse_formula_and_tail(chars, left, next, start)
    None => (None, start)
  }
}

///|
fn parse_formula_or_tail(
  chars : Array[Char],
  left : Formula,
  next : Int32,
  start : Int32,
) -> (Formula?, Int32) {
  let operator_index = skip_formula_spaces(chars, next)
  if operator_index < chars.length() &&
    (chars[operator_index] == '|' || chars[operator_index] == '∨') {
    let (right, right_next) = parse_formula_and(chars, operator_index + 1)
    match right {
      Some(formula) =>
        parse_formula_or_tail(chars, Or(left, formula), right_next, start)
      None => (None, start)
    }
  } else {
    (Some(left), next)
  }
}

///|
fn parse_formula_or(chars : Array[Char], start : Int32) -> (Formula?, Int32) {
  let (initial, next) = parse_formula_and(chars, start)
  match initial {
    Some(left) => parse_formula_or_tail(chars, left, next, start)
    None => (None, start)
  }
}

///|
fn parse_formula_implication(
  chars : Array[Char],
  start : Int32,
) -> (Formula?, Int32) {
  let (left, next) = parse_formula_or(chars, start)
  guard left is Some(left_formula) else { return (None, start) }
  let operator_index = skip_formula_spaces(chars, next)
  if operator_index + 1 < chars.length() &&
    chars[operator_index] == '-' &&
    chars[operator_index + 1] == '>' {
    let (right, right_next) = parse_formula_implication(
      chars,
      operator_index + 2,
    )
    match right {
      Some(right_formula) =>
        (Some(Implication(left_formula, right_formula)), right_next)
      None => (None, start)
    }
  } else if operator_index < chars.length() && chars[operator_index] == '→' {
    let (right, right_next) = parse_formula_implication(
      chars,
      operator_index + 1,
    )
    match right {
      Some(right_formula) =>
        (Some(Implication(left_formula, right_formula)), right_next)
      None => (None, start)
    }
  } else {
    (Some(left_formula), next)
  }
}

///|
fn parse_formula_text(text : String) -> Formula? {
  let chars : Array[Char] = text.iter().collect()
  let (formula, next) = parse_formula_implication(chars, 0)
  match formula {
    Some(parsed) if skip_formula_spaces(chars, next) == chars.length() =>
      Some(parsed)
    _ => None
  }
}

///|
fn parse_space_index_text(text : String) -> Int32? {
  let value = @string.parse_int(text, radix=10) catch { _ => -1 }
  if value >= 0 {
    Some(value)
  } else {
    None
  }
}

///|
fn parse_editor_space_index(editor : EditorModel) -> Int32? {
  match parse_space_index_text(editor.spaceIndexText) {
    Some(index) if index >= 0 && index < Level::space_count(editor.level) =>
      Some(index)
    _ => None
  }
}

///|
fn selected_entity_kind(editor : EditorModel) -> EntityKind? {
  match editor.builder {
    AtomBuilder =>
      Some(
        Term(Atom(if editor.atomName == "" { "?" } else { editor.atomName })),
      )
    Pi1Builder => Some(Token(Pi1))
    Pi2Builder => Some(Token(Pi2))
    SpaceBuilder =>
      match parse_editor_space_index(editor) {
        Some(index) => Some(SpaceBox(index))
        None => None
      }
    _ =>
      match parse_formula_text(editor.formulaText) {
        Some(formula) => Some(Term(formula))
        None => None
      }
  }
}

///|
fn editor_builder_from_value(value : String) -> EditorBuilder {
  match value {
    "pi1" => Pi1Builder
    "pi2" => Pi2Builder
    "space" => SpaceBuilder
    "and" => AndBuilder
    "or" => OrBuilder
    "impl" => ImplBuilder
    "neg" => NegBuilder
    _ => AtomBuilder
  }
}

///|
fn editor_piece_error(editor : EditorModel) -> String? {
  if builder_supports_formula_input(editor.builder) &&
    parse_formula_text(editor.formulaText) is None {
    Some("Use A -> B, A & B, A | B, !A")
  } else if builder_supports_space_input(editor.builder) &&
    parse_editor_space_index(editor) is None {
    Some("Use an existing non-negative space index.")
  } else {
    None
  }
}

///|
fn set_notice(model : AppModel, tone : NoticeTone, text : String) -> AppModel {
  let next_notice_id = model.nextNoticeId + 1
  {
    ..model,
    nextNoticeId: next_notice_id,
    notice: Some({ id: next_notice_id, tone, text, }),
  }
}

///|
fn clear_notice(model : AppModel) -> AppModel {
  { ..model, notice: None, }
}

///|
fn dismiss_notice(model : AppModel, notice_id : Int32) -> AppModel {
  match model.notice {
    Some(notice) if notice.id == notice_id => clear_notice(model)
    _ => model
  }
}

///|
fn parse_opening_offset(text : String) -> Int32? {
  if text == "" {
    None
  } else {
    parse_space_index_text(text)
  }
}

///|
fn opening_portal_text(value : SpaceOpening?) -> String {
  match value {
    Some(opening) => opening.viaPortal
    None => ""
  }
}

///|
fn opening_offset_text(value : SpaceOpening?) -> String {
  match value {
    Some(opening) => "\{opening.offset}"
    None => ""
  }
}

///|
fn updated_opening(
  current : SpaceOpening?,
  offset~ : Int32? = match current {
    Some(value) => Some(value.offset)
    None => None
  },
  via_portal~ : String = opening_portal_text(current),
) -> SpaceOpening? {
  match offset {
    Some(value) if via_portal != "" => Some(opening(value, via_portal))
    _ => None
  }
}

///|
fn apply_editor_change(
  model : AppModel,
  updater : (Level) -> Level,
) -> AppModel {
  let prev = model.editor.level
  let next = updater(prev)
  if next == prev {
    model
  } else {
    {
      ..model,
      notice: None,
      shareCode: None,
      editor: {
        ..model.editor,
        level: next,
        activeSpace: clamp_editor_space_index(next, model.editor.activeSpace),
        history: @list.cons(prev, model.editor.history),
      },
    }
  }
}

///|
fn set_editor_level(model : AppModel, level : Level) -> AppModel {
  {
    ..model,
    notice: None,
    shareCode: None,
    editor: {
      ..model.editor,
      level,
      activeSpace: clamp_editor_space_index(level, level.playerStartLoc.space),
      history: List([]),
    },
  }
}

///|
fn normalize_editor_level(level : Level) -> Level {
  if is_builtin_level(level.id) {
    { ..level, id: now_millis(), }
  } else {
    level
  }
}

///|
fn find_custom_level(levels : Array[Level], level_id : Int32) -> Level? {
  match levels.search_by(level => level.id == level_id) {
    Some(index) => Some(levels[index])
    None => None
  }
}

///|
fn upsert_custom_level(levels : Array[Level], level : Level) -> Array[Level] {
  let next = [level]
  for existing in levels {
    if existing.id != level.id {
      next.push(existing)
    }
  }
  next
}

///|
fn delete_custom_level(levels : Array[Level], level_id : Int32) -> Array[Level] {
  levels.filter(level => level.id != level_id)
}

///|
fn replay_export_name(model : AppModel) -> String {
  "replay_level_\{model_level_id(model.gameModel)}.json"
}

///|
fn level_export_name(level : Level) -> String {
  "level_\{level.id}.json"
}

///|
fn share_absolute_url(model : AppModel, code : String) -> String {
  match model.currentUrl {
    Some(url) =>
      { ..url, path: "", query: None, fragment: Some("share=\{code}"), }.to_string()
    None => share_route_url(code)
  }
}

///|
fn editor_from_live_board(model : AppModel) -> Level {
  let game = model.gameModel
  let base = current_or_editor_level(model)
  let level_id = model_level_id(game)
  let is_builtin = is_builtin_level(level_id)
  let level = model_to_level(game, base)
  if is_builtin {
    { ..level, id: now_millis(), name: "\{base.name} (Remix)", }
  } else {
    { ..level, id: model.editor.level.id, name: model.editor.level.name, }
  }
}

///|
fn editor_undo(model : AppModel) -> AppModel {
  if model.editor.history.length() == 0 {
    model
  } else {
    let prev = model.editor.history.unsafe_nth(0)
    let rest = model.editor.history.drop(1)
    {
      ..model,
      shareCode: None,
      editor: { ..model.editor, level: prev, history: rest, },
    }
  }
}

///|
#cfg(target="js")
extern "js" fn initial_viewport_width() -> Int32 = "() => window.innerWidth"

///|
#cfg(target="js")
extern "js" fn initial_viewport_height() -> Int32 = "() => window.innerHeight"

///|
fn initial_viewport() -> ViewportSize {
  { width: initial_viewport_width(), height: initial_viewport_height(), }
}

///|
fn now_millis() -> Int32 {
  @env.now().to_int()
}

///|
fn parse_int_or(text : String, fallback : Int32) -> Int32 {
  @string.parse_int(text, radix=10) catch {
    _ => fallback
  }
}
