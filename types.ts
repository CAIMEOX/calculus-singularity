import Core, {
  type BoardProjectionView,
  type ReplayProjectionView,
  type BackupProjectionView,
  projectBoardView,
  projectReplayView,
  projectBackupsView,
  boardProjectionView,
  replayProjectionView,
  backupProjectionView,
} from "./core";
// Core Data Structures for the Logic Game

export type KindType =
  | "Atom"
  | "And"
  | "Neg"
  | "Pi1"
  | "Pi2"
  | "Implication"
  | "Wall";

export type Kind = "abstract-kind";
export type Backup = "abstract-backup";
export type GameModel = "abstract-game-model";
export type Model = GameModel;
export type Dim = "abstract-dim";
export type List<_T> = "abstract-list";

export interface Position {
  x: number;
  y: number;
}

export interface Box {
  id: string;
  kind: Kind;
  position: Position;
}

export interface Target {
  id: string;
  position: Position;
  requiredKind?: Kind; // If null, any box satisfies it
}

export interface Level {
  id: number;
  name: string;
  description: string;
  width: number;
  height: number;
  playerStart: Position;
  boxes: Box[];
  targets: Target[];
}

export interface ReplayData {
  levelId: number;
  timestamp: number;
  moves: Direction[];
}

export type BoardProjection = "abstract-board-projection";
export type ReplayProjection = "abstract-replay-projection";
export type BackupProjection = "abstract-backup-projection";
export type { BoardProjectionView, ReplayProjectionView, BackupProjectionView };

export enum Direction {
  Up = 0,
  Down = 1,
  Left = 2,
  Right = 3,
}

export enum Tool {
  Wall = 0,
  Player = 1,
  Target = 2,
  Box = 3,
  Eraser = 4,
}

// Embedded DSL / Factory for constructing Kinds
export const KF = {
  Atom: (name: string): Kind => Core.mk_atom(name),
  Pi1: (): Kind => Core.mk_pi1(),
  Pi2: (): Kind => Core.mk_pi2(),
  And: (l: Kind, r: Kind): Kind => Core.mk_and(l, r),
  Impl: (l: Kind, r: Kind): Kind => Core.mk_implication(l, r),
  Neg: (i: Kind): Kind => Core.mk_neg(i),
  Wall: (): Kind => Core.mk_wall(),
};

const {
  resizeLevel,
  insertGrid,
  deleteGrid,
  updateCell,
  resetLevel,
  newLevel,
  kindInner,
  kindLeft,
  kindName,
  kindRight,
  kindToTag,
  kindToString,
  updateModel,
  undo,
  jumpToHistory,
  keyToDirection,
  keyControlAction,
  keyActionNone,
  keyActionUndo,
  keyActionReset,
  keyActionOpenBackups,
  keyActionCloseBackups,
  keyActionOpenMenu,
  applyReplay,
  projectBoard,
  projectReplay,
  projectBackups,
  boardProjectionLevelId,
  boardProjectionWidth,
  boardProjectionHeight,
  boardProjectionPlayer,
  boardProjectionBoxes,
  boardProjectionTargets,
  boardProjectionMoveCount,
  boardProjectionIsSolved,
  replayProjectionLiveLevelId,
  replayProjectionLiveMoveCount,
  replayProjectionLiveIsSolved,
  replayProjectionDisplayModel,
  replayProjectionDisplayMoveCount,
  replayProjectionIsHistoryView,
  backupProjectionTimestamp,
  backupProjectionWidth,
  backupProjectionHeight,
  backupProjectionPlayer,
  backupProjectionMoveCount,
  backupProjectionTermPositions,
  createBackup,
  restoreBackup,
  revBackup,
  modelLevelId,
  modelWidth,
  modelHeight,
  modelPlayer,
  modelMoveCount,
  modelIsSolved,
  modelBoxes,
  modelTargets,
  modelInputHistory,
  modelHasUndo,
  modelBackupCount,
  backupTimestamp,
  backupWidth,
  backupHeight,
  backupPlayer,
  backupMoveCount,
  backupBoxes,
  indexHistory,
  mkX,
  mkY,
  listToArray,
  saveLevel,
  loadLevel,
  getLevels
} = Core;

export {
  resizeLevel,
  insertGrid,
  deleteGrid,
  updateCell,
  resetLevel,
  newLevel,
  kindInner,
  kindLeft,
  kindName,
  kindRight,
  kindToTag,
  kindToString,
  updateModel,
  undo,
  jumpToHistory,
  keyToDirection,
  keyControlAction,
  keyActionNone,
  keyActionUndo,
  keyActionReset,
  keyActionOpenBackups,
  keyActionCloseBackups,
  keyActionOpenMenu,
  applyReplay,
  projectBoard,
  projectReplay,
  projectBackups,
  boardProjectionLevelId,
  boardProjectionWidth,
  boardProjectionHeight,
  boardProjectionPlayer,
  boardProjectionBoxes,
  boardProjectionTargets,
  boardProjectionMoveCount,
  boardProjectionIsSolved,
  replayProjectionLiveLevelId,
  replayProjectionLiveMoveCount,
  replayProjectionLiveIsSolved,
  replayProjectionDisplayModel,
  replayProjectionDisplayMoveCount,
  replayProjectionIsHistoryView,
  backupProjectionTimestamp,
  backupProjectionWidth,
  backupProjectionHeight,
  backupProjectionPlayer,
  backupProjectionMoveCount,
  backupProjectionTermPositions,
  boardProjectionView,
  replayProjectionView,
  backupProjectionView,
  projectBoardView,
  projectReplayView,
  projectBackupsView,
  createBackup,
  restoreBackup,
  revBackup,
  modelLevelId,
  modelWidth,
  modelHeight,
  modelPlayer,
  modelMoveCount,
  modelIsSolved,
  modelBoxes,
  modelTargets,
  modelInputHistory,
  modelHasUndo,
  modelBackupCount,
  backupTimestamp,
  backupWidth,
  backupHeight,
  backupPlayer,
  backupMoveCount,
  backupBoxes,
  indexHistory,
  mkX,
  mkY,
  listToArray,
  saveLevel,
  loadLevel,
  getLevels
};

export function isSamePos(a: Position, b: Position): boolean {
  return a.x === b.x && a.y === b.y;
}
