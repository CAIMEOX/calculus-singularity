import {
  Kind,
  Model,
  Level,
  GameModel,
  Position,
  Dim,
  List,
  Snapshot,
  Direction,
} from "./types";

import * as real from "./logic/target/js/release/build/src/src.js";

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

  revBackup(model: Model): Array<{
    timestamp: number;
    model: Snapshot;
  }>;

  indexHistory(model: Model, index: Int): Model;
  saveLevel(level: Level): String;
  loadLevel(data: String): Level | null;
  getLevels(): Array<Level>;
}

const api = real as unknown as SrcAPI;

export default api;
