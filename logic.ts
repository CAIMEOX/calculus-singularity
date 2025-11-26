
import { GameModel, Position, Direction, Box, Kind, isSamePos, areKindsEqual, Level } from './types';

// --- Core Logic ---

const getNextPos = (pos: Position, dir: Direction): Position => {
  switch (dir) {
    case 'UP': return { x: pos.x, y: pos.y - 1 };
    case 'DOWN': return { x: pos.x, y: pos.y + 1 };
    case 'LEFT': return { x: pos.x - 1, y: pos.y };
    case 'RIGHT': return { x: pos.x + 1, y: pos.y };
  }
};

const isOutOfBounds = (model: GameModel, pos: Position): boolean => {
  return pos.x < 0 || pos.y < 0 || pos.x >= model.width || pos.y >= model.height;
};

const getBoxAt = (model: GameModel, pos: Position): Box | undefined => {
  return model.boxes.find(b => isSamePos(b.position, pos));
};

const isMovable = (box: Box): boolean => {
  return box.kind.type !== 'Wall';
};

// The core Logical Composition function (The "Squish" logic)
const composeKinds = (pusher: Kind, receiver: Kind): Kind | null => {
  if (pusher.type === 'Wall' || receiver.type === 'Wall') return null;

  // 1. Projection 1: Pi1 + And(A, B) -> A
  if (pusher.type === 'Pi1' && receiver.type === 'And') {
    return receiver.left!;
  }
  
  // 2. Projection 2: Pi2 + And(A, B) -> B
  if (pusher.type === 'Pi2' && receiver.type === 'And') {
    return receiver.right!;
  }

  // 3. Modus Ponens: A + (A -> B) -> B
  if (receiver.type === 'Implication') {
    if (areKindsEqual(pusher, receiver.left!)) {
      return receiver.right!;
    }
  }

  // 4. Double Negation: Neg + Neg(A) -> A
  if (pusher.type === 'Neg' && receiver.type === 'Neg') {
    return receiver.inner!;
  }

  // 5. Negation construction: Neg + A -> Neg(A)
  if (pusher.type === 'Neg') {
    return { type: 'Neg', inner: receiver };
  }

  // 6. Conjunction Construction: A + B -> And(A, B)
  // Check if they are compatible terms (e.g., don't combine Pi1 and Pi2 into And(Pi1, Pi2) unless desired, but assuming yes for now)
  return { type: 'And', left: pusher, right: receiver };
};

export const updateModel = (model: GameModel, action: Direction): GameModel => {
  if (model.isSolved) return model;

  const nextPlayerPos = getNextPos(model.player, action);

  // 1. Check Bounds for Player
  if (isOutOfBounds(model, nextPlayerPos)) {
    return model;
  }

  // 2. Check Box Interaction
  const firstBox = getBoxAt(model, nextPlayerPos);

  if (!firstBox) {
    // Simple move into empty space
    return {
      ...model,
      player: nextPlayerPos,
      moveCount: model.moveCount + 1,
      inputHistory: [...model.inputHistory, action],
      history: [...model.history, stripHistory(model)] 
    };
  }

  // If first box is a wall, we can't move into it.
  if (firstBox.kind.type === 'Wall') {
    return model;
  }

  // Chain Logic
  const chain: Box[] = [firstBox];
  let currentPos = firstBox.position;
  let blockedBy: Box | 'BOUNDS' | null = null;
  
  while (true) {
    const nextPosInChain = getNextPos(currentPos, action);
    
    if (isOutOfBounds(model, nextPosInChain)) {
        blockedBy = 'BOUNDS';
        break;
    }

    const nextBox = getBoxAt(model, nextPosInChain);
    if (nextBox) {
      if (nextBox.kind.type === 'Wall') {
        blockedBy = nextBox;
        break; // Stop at wall
      }
      chain.push(nextBox);
      currentPos = nextPosInChain;
    } else {
      // Empty space found
      blockedBy = null;
      break;
    }
  }

  if (blockedBy !== null) {
      // The chain is blocked. Attempt squish.
      return attemptSquish(model, action, chain);
  } else {
      // The chain is free to move.
      return pushChain(model, action, chain);
  }
};

// Strip history and backups to create a lightweight snapshot
const stripHistory = (m: GameModel): Omit<GameModel, 'history' | 'backups'> => {
    const { history, backups, ...rest } = m;
    return rest;
};

const pushChain = (model: GameModel, dir: Direction, chain: Box[]): GameModel => {
  const newBoxes = model.boxes.map(b => {
    if (chain.some(cb => cb.id === b.id)) {
      return { ...b, position: getNextPos(b.position, dir) };
    }
    return b;
  });

  return checkWinCondition({
    ...model,
    player: getNextPos(model.player, dir),
    boxes: newBoxes,
    moveCount: model.moveCount + 1,
    inputHistory: [...model.inputHistory, dir],
    history: [...model.history, stripHistory(model)]
  });
};

const attemptSquish = (model: GameModel, dir: Direction, chain: Box[]): GameModel => {
  // Logic: "trigger Logical Composition in the nearest two boxes to player"
  
  if (chain.length < 2) {
    return model; 
  }

  const pusherBox = chain[0];
  const receiverBox = chain[1];

  // Compose
  const newKind = composeKinds(pusherBox.kind, receiverBox.kind);

  if (!newKind) {
      return model; // Cannot compose
  }

  // Create new merged box
  // Takes receiver's spot.
  const newBox: Box = {
    id: `${pusherBox.id}-${receiverBox.id}-${Date.now()}`, 
    kind: newKind,
    position: receiverBox.position
  };

  // Remove pusher and receiver, add newBox
  const remainingBoxes = model.boxes.filter(b => b.id !== pusherBox.id && b.id !== receiverBox.id);
  
  // The rest of the chain (B3...BN) stays put because B2's spot is taken by NewBox.
  const finalBoxes = [...remainingBoxes, newBox];

  // Player moves into Pusher's old spot
  const newPlayerPos = pusherBox.position;

  return checkWinCondition({
    ...model,
    player: newPlayerPos,
    boxes: finalBoxes,
    moveCount: model.moveCount + 1,
    inputHistory: [...model.inputHistory, dir],
    history: [...model.history, stripHistory(model)]
  });
};

const checkWinCondition = (model: GameModel): GameModel => {
  // Check if every target is satisfied
  const allSolved = model.targets.every(target => {
    // Only check against non-wall boxes
    const boxOnTarget = model.boxes.find(b => 
        isSamePos(b.position, target.position) && b.kind.type !== 'Wall'
    );
    if (!boxOnTarget) return false;
    
    if (!target.requiredKind) return true; // Any box works
    
    return areKindsEqual(target.requiredKind, boxOnTarget.kind);
  });

  return { ...model, isSolved: allSolved };
};

export const undo = (model: GameModel): GameModel => {
  if (model.history.length === 0) return model;
  const previous = model.history[model.history.length - 1];
  return {
    ...previous,
    backups: model.backups, 
    history: model.history.slice(0, -1)
  };
};

export const createBackup = (model: GameModel): GameModel => {
    const snapshot = stripHistory(model);
    return {
        ...model,
        backups: [
            ...model.backups, 
            { timestamp: Date.now(), model: snapshot }
        ]
    };
};

export const restoreBackup = (model: GameModel, backupId: number): GameModel => {
    const backup = model.backups.find(b => b.timestamp === backupId);
    if (!backup) return model;

    return {
        ...backup.model,
        history: [], 
        backups: model.backups 
    };
};

export const resetLevel = (level: Level): GameModel => {
   const boxes = level.boxes.map((b: any) => ({...b, kind: JSON.parse(JSON.stringify(b.kind))}));
   return {
     levelId: level.id,
     width: level.width,
     height: level.height,
     player: { ...level.playerStart },
     boxes: boxes,
     targets: [...level.targets],
     moveCount: 0,
     inputHistory: [],
     history: [],
     backups: [],
     isSolved: false
   };
};

export const createEmptyLevel = (): Level => ({
    id: Date.now(),
    name: "New Level",
    description: "Description",
    width: 8,
    height: 8,
    playerStart: { x: 1, y: 1 },
    boxes: [],
    targets: []
});

// Reconstruct a GameModel from a specific point in history
export const jumpToHistory = (model: GameModel, index: number): GameModel => {
  // If index matches current, do nothing
  if (index >= model.moveCount) return model;
  
  // Guard against negative index
  if (index < 0) index = 0;
  
  // Get snapshot at that index (snapshot stores state after index number of moves? No, see logic below)
  // history[0] = State with moveCount 0.
  // history[1] = State with moveCount 1.
  // So history[index] gives us the state matching that move count.
  
  const snapshot = model.history[index];
  if (!snapshot) return model; // Safety

  // We must reconstruct the history array up to this point so the new model has a history
  const restoredHistory = model.history.slice(0, index);
  
  return {
      ...snapshot,
      // Rehydrate properties stripped by stripHistory
      history: restoredHistory,
      backups: model.backups, // Preserve backups across jumps
      // Input history must also be truncated to match the state
      inputHistory: model.inputHistory.slice(0, index),
      isSolved: false // Assuming we aren't jumping to a solved state (or if we are, snapshot has it?)
      // Actually snapshot has isSolved. stripHistory keeps it.
  } as GameModel;
};
