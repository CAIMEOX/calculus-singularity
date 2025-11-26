
// Core Data Structures for the Logic Game

export type KindType = 
  | 'Atom' 
  | 'And' 
  | 'Neg' 
  | 'Pi1' 
  | 'Pi2' 
  | 'Implication'
  | 'Wall';

export interface Kind {
  type: KindType;
  name?: string;      // For Atom
  left?: Kind;        // For And, Implication
  right?: Kind;       // For And, Implication
  inner?: Kind;       // For Neg
}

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

export interface GameModel {
  levelId: number;
  width: number;
  height: number;
  player: Position;
  boxes: Box[];
  targets: Target[];
  moveCount: number;
  inputHistory: Direction[]; // Track sequence of moves
  history: Omit<GameModel, 'history' | 'backups'>[]; // For Undo, avoid recursive types
  backups: { timestamp: number; model: Omit<GameModel, 'history' | 'backups'> }[];
  isSolved: boolean;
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

export type Direction = 'UP' | 'DOWN' | 'LEFT' | 'RIGHT';

export type Tool = 'WALL' | 'PLAYER' | 'TARGET' | 'BOX' | 'ERASER';

// Helper to compare positions
export const isSamePos = (p1: Position, p2: Position) => p1.x === p2.x && p1.y === p2.y;

// Helper for deep equality of Kinds
export const areKindsEqual = (k1: Kind, k2: Kind): boolean => {
  if (k1.type !== k2.type) return false;
  switch (k1.type) {
    case 'Atom': return k1.name === k2.name;
    case 'And': return areKindsEqual(k1.left!, k2.left!) && areKindsEqual(k1.right!, k2.right!);
    case 'Implication': return areKindsEqual(k1.left!, k2.left!) && areKindsEqual(k1.right!, k2.right!);
    case 'Neg': return areKindsEqual(k1.inner!, k2.inner!);
    case 'Pi1': return true;
    case 'Pi2': return true;
    case 'Wall': return true;
    default: return false;
  }
};

// String representation for debugging/UI
export const kindToString = (k: Kind): string => {
  switch (k.type) {
    case 'Atom': return k.name || '?';
    case 'And': return `(${kindToString(k.left!)} ∧ ${kindToString(k.right!)})`;
    case 'Implication': return `(${kindToString(k.left!)} → ${kindToString(k.right!)})`;
    case 'Neg': return `¬${kindToString(k.inner!)}`;
    case 'Pi1': return 'π₁';
    case 'Pi2': return 'π₂';
    case 'Wall': return 'Wall';
    default: return '?';
  }
};

// Embedded DSL / Factory for constructing Kinds
export const KF = {
    Atom: (name: string): Kind => ({ type: 'Atom', name }),
    Pi1: (): Kind => ({ type: 'Pi1' }),
    Pi2: (): Kind => ({ type: 'Pi2' }),
    And: (l: Kind, r: Kind): Kind => ({ type: 'And', left: l, right: r }),
    Impl: (l: Kind, r: Kind): Kind => ({ type: 'Implication', left: l, right: r }),
    Neg: (i: Kind): Kind => ({ type: 'Neg', inner: i }),
    Wall: (): Kind => ({ type: 'Wall' }),
};
