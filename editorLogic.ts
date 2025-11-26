
import { Level, Position, Kind, KF, Tool, isSamePos } from './types';

// --- Pure Logic Functions for Level Editor ---

export const resizeLevel = (level: Level, dim: 'width' | 'height', val: number): Level => {
  if (isNaN(val)) return level;
  const v = Math.max(3, Math.min(20, val));
  
  const newBoxes = level.boxes.filter(b => 
     (dim === 'width' ? b.position.x < v : true) && 
     (dim === 'height' ? b.position.y < v : true)
  );
  
  const newTargets = level.targets.filter(t => 
      (dim === 'width' ? t.position.x < v : true) && 
      (dim === 'height' ? t.position.y < v : true)
  );

  let newPlayer = level.playerStart;
  if (dim === 'width' && newPlayer.x >= v) newPlayer = { ...newPlayer, x: v - 1 };
  if (dim === 'height' && newPlayer.y >= v) newPlayer = { ...newPlayer, y: v - 1 };

  return { 
      ...level, 
      [dim]: v, 
      boxes: newBoxes, 
      targets: newTargets, 
      playerStart: newPlayer 
  };
};

export const insertGrid = (level: Level, axis: 'X' | 'Y', offset: number): Level => {
  const p = level.playerStart;
  // Insert relative to player
  const threshold = axis === 'X' ? p.x + offset : p.y + offset;
  
  if ((axis === 'X' && level.width >= 20) || (axis === 'Y' && level.height >= 20)) return level; 

  const shift = (pos: number, t: number) => pos >= t ? pos + 1 : pos;

  const newBoxes = level.boxes.map(b => ({
    ...b,
    position: {
      x: axis === 'X' ? shift(b.position.x, threshold) : b.position.x,
      y: axis === 'Y' ? shift(b.position.y, threshold) : b.position.y
    }
  }));

  const newTargets = level.targets.map(t => ({
    ...t,
    position: {
      x: axis === 'X' ? shift(t.position.x, threshold) : t.position.x,
      y: axis === 'Y' ? shift(t.position.y, threshold) : t.position.y
    }
  }));

  // If we inserted 'before' or 'at' the player (offset 0), the player must shift too
  let newPlayer = { ...p };
  if (offset === 0) {
    if (axis === 'X') newPlayer.x += 1;
    else newPlayer.y += 1;
  }

  return {
      ...level,
      width: axis === 'X' ? level.width + 1 : level.width,
      height: axis === 'Y' ? level.height + 1 : level.height,
      boxes: newBoxes,
      targets: newTargets,
      playerStart: newPlayer
  };
};

export const deleteGrid = (level: Level, axis: 'X' | 'Y'): Level => {
  const p = level.playerStart;
  const index = axis === 'X' ? p.x : p.y;
  const max = axis === 'X' ? level.width : level.height;

  if (max <= 3) return level; 

  const shouldKeep = (pos: Position) => (axis === 'X' ? pos.x !== index : pos.y !== index);
  
  const shift = (pos: Position): Position => {
     if (axis === 'X') {
         if (pos.x > index) return { ...pos, x: pos.x - 1 };
     } else {
         if (pos.y > index) return { ...pos, y: pos.y - 1 };
     }
     return pos;
  };

  const newBoxes = level.boxes.filter(b => shouldKeep(b.position)).map(b => ({...b, position: shift(b.position)}));
  const newTargets = level.targets.filter(t => shouldKeep(t.position)).map(t => ({...t, position: shift(t.position)}));
  
  let newPlayer = { ...p };
  if (axis === 'X') {
      if (p.x === max - 1) newPlayer.x = p.x - 1;
      else if (p.x > index) newPlayer.x = p.x - 1; 
  } else {
      if (p.y === max - 1) newPlayer.y = p.y - 1;
      else if (p.y > index) newPlayer.y = p.y - 1;
  }

  return {
      ...level,
      width: axis === 'X' ? max - 1 : level.width,
      height: axis === 'Y' ? max - 1 : level.height,
      boxes: newBoxes,
      targets: newTargets,
      playerStart: newPlayer
  };
};

export const updateCell = (level: Level, pos: Position, tool: Tool, selectedKind: Kind): Level => {
  if (tool === 'WALL') {
      const existing = level.boxes.find(b => isSamePos(b.position, pos));
      if (existing && existing.kind.type === 'Wall') {
          return { ...level, boxes: level.boxes.filter(b => b.id !== existing.id) };
      } else {
          const newBoxes = level.boxes.filter(b => !isSamePos(b.position, pos));
          newBoxes.push({ id: `w-${pos.x}-${pos.y}-${Date.now()}`, position: pos, kind: KF.Wall() });
          return { ...level, boxes: newBoxes };
      }
  } else if (tool === 'PLAYER') {
      return { ...level, playerStart: pos };
  } else if (tool === 'TARGET') {
      const existing = level.targets.find(t => isSamePos(t.position, pos));
      if (existing) {
           return { ...level, targets: level.targets.filter(t => t.id !== existing.id) };
      } else {
          return { ...level, targets: [...level.targets, { id: `t-${pos.x}-${pos.y}`, position: pos, requiredKind: selectedKind }] };
      }
  } else if (tool === 'BOX') {
      const newBoxes = level.boxes.filter(b => !isSamePos(b.position, pos));
      newBoxes.push({ id: `b-${pos.x}-${pos.y}-${Date.now()}`, position: pos, kind: JSON.parse(JSON.stringify(selectedKind)) });
      return { ...level, boxes: newBoxes };
  } else if (tool === 'ERASER') {
      const newBoxes = level.boxes.filter(b => !isSamePos(b.position, pos));
      const newTargets = level.targets.filter(t => !isSamePos(t.position, pos));
      return { ...level, boxes: newBoxes, targets: newTargets };
  }
  return level;
};
