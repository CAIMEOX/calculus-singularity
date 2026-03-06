import {
  Kind,
  Box,
  Target,
  Backup,
  Model,
  Level,
  GameModel,
  Position,
  Dim,
  List,
  Direction,
} from "./types";

import * as real from "./logic/_build/js/debug/build/src/src.js";

export type Int = number;
export type String = string;

type BoardProjectionHandle = {
  readonly __opaque_board_projection: unique symbol;
};
type ReplayProjectionHandle = {
  readonly __opaque_replay_projection: unique symbol;
};
type BackupProjectionHandle = {
  readonly __opaque_backup_projection: unique symbol;
};

export interface SrcAPI {
  mk_wall(): Kind;

  mk_neg(inner: Kind): Kind;

  mk_implication(left: Kind, right: Kind): Kind;

  mk_and(left: Kind, right: Kind): Kind;

  mk_pi2(): Kind;

  mk_pi1(): Kind;

  mk_atom(name: String): Kind;

  newLevel(): Level;

  updateModel(model: Model, dir: Int): Model;

  restoreBackup(model: Model, id: Int): Model;

  createBackup(model: Model, timestamp: Int): Model;

  undo(model: Model): Model;

  resetLevel(level: Level): Model;

  jumpToHistory(model: GameModel, index: Int): GameModel;
  keyToDirection(key: String): Direction | undefined;
  keyControlAction(
    key: String,
    ctrl: boolean,
    meta: boolean,
    is_solved: boolean,
    show_backups: boolean
  ): Int;
  keyActionNone(): Int;
  keyActionUndo(): Int;
  keyActionReset(): Int;
  keyActionOpenBackups(): Int;
  keyActionCloseBackups(): Int;
  keyActionOpenMenu(): Int;
  applyReplay(level: Level, moves: Array<Direction>): GameModel;
  projectBoard(model: Model): BoardProjectionHandle;
  projectReplay(model: Model, history_index: Int): ReplayProjectionHandle;
  projectBackups(model: Model): Array<BackupProjectionHandle>;
  boardProjectionLevelId(proj: BoardProjectionHandle): Int;
  boardProjectionWidth(proj: BoardProjectionHandle): Int;
  boardProjectionHeight(proj: BoardProjectionHandle): Int;
  boardProjectionPlayer(proj: BoardProjectionHandle): Position;
  boardProjectionBoxes(proj: BoardProjectionHandle): Array<Box>;
  boardProjectionTargets(proj: BoardProjectionHandle): Array<Target>;
  boardProjectionMoveCount(proj: BoardProjectionHandle): Int;
  boardProjectionIsSolved(proj: BoardProjectionHandle): boolean;
  replayProjectionLiveLevelId(proj: ReplayProjectionHandle): Int;
  replayProjectionLiveMoveCount(proj: ReplayProjectionHandle): Int;
  replayProjectionLiveIsSolved(proj: ReplayProjectionHandle): boolean;
  replayProjectionDisplayModel(proj: ReplayProjectionHandle): GameModel;
  replayProjectionDisplayMoveCount(proj: ReplayProjectionHandle): Int;
  replayProjectionIsHistoryView(proj: ReplayProjectionHandle): boolean;
  backupProjectionTimestamp(proj: BackupProjectionHandle): Int;
  backupProjectionWidth(proj: BackupProjectionHandle): Int;
  backupProjectionHeight(proj: BackupProjectionHandle): Int;
  backupProjectionPlayer(proj: BackupProjectionHandle): Position;
  backupProjectionMoveCount(proj: BackupProjectionHandle): Int;
  backupProjectionTermPositions(proj: BackupProjectionHandle): Array<Position>;

  updateCell(
    level: Level,
    pos: Position,
    tool: Int,
    selected_kind: Kind
  ): Level;

  deleteGrid(level: Level, axis: Dim): Level;

  insertGrid(level: Level, axis: Dim, offset: Int): Level;

  resizeLevel(level: Level, dim: Dim, val: Int): Level;

  kindToString(kind: Kind): String;

  kindToTag(kind: Kind): String;

  mkX(): Dim;
  mkY(): Dim;

  kindInner(kind: Kind): Kind;
  kindRight(kind: Kind): Kind;
  kindLeft(kind: Kind): Kind;
  kindName(kind: Kind): String;

  listToArray(lst: List<Direction>): Direction[];

  modelLevelId(model: Model): Int;
  modelWidth(model: Model): Int;
  modelHeight(model: Model): Int;
  modelPlayer(model: Model): Position;
  modelMoveCount(model: Model): Int;
  modelIsSolved(model: Model): boolean;
  modelBoxes(model: Model): Array<Box>;
  modelTargets(model: Model): Array<Target>;
  modelInputHistory(model: Model): Array<Direction>;
  modelHasUndo(model: Model): boolean;
  modelBackupCount(model: Model): Int;

  revBackup(model: Model): Array<Backup>;
  backupTimestamp(backup: Backup): Int;
  backupWidth(backup: Backup): Int;
  backupHeight(backup: Backup): Int;
  backupPlayer(backup: Backup): Position;
  backupMoveCount(backup: Backup): Int;
  backupBoxes(backup: Backup): Array<Box>;

  indexHistory(model: Model, index: Int): Model;
  saveLevel(level: Level): String;
  loadLevel(data: String): Level | null;
  getLevels(): Array<Level>;
}

const api = real as unknown as SrcAPI;

export interface BoardProjectionView {
  levelId: Int;
  width: Int;
  height: Int;
  player: Position;
  boxes: Array<Box>;
  targets: Array<Target>;
  moveCount: Int;
  isSolved: boolean;
}

export interface ReplayProjectionView {
  liveLevelId: Int;
  liveMoveCount: Int;
  liveIsSolved: boolean;
  displayModel: GameModel;
  displayMoveCount: Int;
  isHistoryView: boolean;
}

export interface BackupProjectionView {
  timestamp: Int;
  width: Int;
  height: Int;
  player: Position;
  moveCount: Int;
  termPositions: Array<Position>;
}

function boardProjectionView(proj: BoardProjectionHandle): BoardProjectionView {
  return {
    levelId: api.boardProjectionLevelId(proj),
    width: api.boardProjectionWidth(proj),
    height: api.boardProjectionHeight(proj),
    player: api.boardProjectionPlayer(proj),
    boxes: api.boardProjectionBoxes(proj),
    targets: api.boardProjectionTargets(proj),
    moveCount: api.boardProjectionMoveCount(proj),
    isSolved: api.boardProjectionIsSolved(proj),
  };
}

function replayProjectionView(proj: ReplayProjectionHandle): ReplayProjectionView {
  return {
    liveLevelId: api.replayProjectionLiveLevelId(proj),
    liveMoveCount: api.replayProjectionLiveMoveCount(proj),
    liveIsSolved: api.replayProjectionLiveIsSolved(proj),
    displayModel: api.replayProjectionDisplayModel(proj),
    displayMoveCount: api.replayProjectionDisplayMoveCount(proj),
    isHistoryView: api.replayProjectionIsHistoryView(proj),
  };
}

function backupProjectionView(proj: BackupProjectionHandle): BackupProjectionView {
  return {
    timestamp: api.backupProjectionTimestamp(proj),
    width: api.backupProjectionWidth(proj),
    height: api.backupProjectionHeight(proj),
    player: api.backupProjectionPlayer(proj),
    moveCount: api.backupProjectionMoveCount(proj),
    termPositions: api.backupProjectionTermPositions(proj),
  };
}

export function projectBoardView(model: Model): BoardProjectionView {
  return boardProjectionView(api.projectBoard(model));
}

export function projectReplayView(
  model: Model,
  historyIndex: Int
): ReplayProjectionView {
  return replayProjectionView(api.projectReplay(model, historyIndex));
}

export function projectBackupsView(model: Model): Array<BackupProjectionView> {
  return api.projectBackups(model).map(backupProjectionView);
}

export default api;
