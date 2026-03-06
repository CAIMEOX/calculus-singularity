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

export default api;
