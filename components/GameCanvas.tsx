
import React, { useMemo } from 'react';
import {
  GameModel,
  isSamePos,
  Box,
  Position,
  kindToTag,
  modelWidth,
  modelHeight,
  modelBoxes,
  modelTargets,
  modelPlayer,
} from '../types';
import { KindRenderer } from './KindRenderer';
import { User, Flag } from 'lucide-react';

interface Props {
  model: GameModel;
  hoveredBox: Box | null;
  onHoverBox: (box: Box | null) => void;
  onCellClick?: (pos: Position) => void;
}

export const GameCanvas: React.FC<Props> = ({ model, hoveredBox, onHoverBox, onCellClick }) => {
  const width = modelWidth(model);
  const height = modelHeight(model);
  const boxes = modelBoxes(model);
  const targets = modelTargets(model);
  const player = modelPlayer(model);
  const gridStyle = {
    display: 'grid',
    gridTemplateColumns: `repeat(${width}, minmax(0, 1fr))`,
    gridTemplateRows: `repeat(${height}, minmax(0, 1fr))`,
    aspectRatio: `${width} / ${height}`,
    width: '100%',
    maxWidth: '600px'
  };

  const cells = useMemo(() => {
    const list : Position[] = [];
    for (let y = 0; y < height; y++) {
      for (let x = 0; x < width; x++) {
        list.push({ x, y });
      }
    }
    return list;
  }, [width, height]);

  return (
    <div className="relative p-4 bg-stone-200 dark:bg-stone-800 rounded-lg shadow-inner overflow-hidden transition-colors duration-300">
      <div style={gridStyle} className="gap-1 mx-auto">
        {cells.map((pos) => {
          const target = targets.find(t => isSamePos(t.position, pos));
          const box = boxes.find(b => isSamePos(b.position, pos));
          const isPlayer = isSamePos(player, pos);
          const isWall = box && kindToTag(box?.kind) === 'Wall';

          const key = `${pos.x}-${pos.y}`;
          const isBoxHovered = box && hoveredBox && box.id === hoveredBox.id;

          // Determine Cell Background (Floor)
          let bgClass = "bg-stone-100 dark:bg-stone-900";
          if (target) bgClass = "bg-stone-300 dark:bg-stone-700 border-2 border-dashed border-stone-400 dark:border-stone-500";

          return (
            <div
              key={key}
              className={`relative flex items-center justify-center rounded-sm transition-all duration-200 ${bgClass} ${onCellClick ? 'cursor-pointer hover:bg-stone-200 dark:hover:bg-stone-800' : ''}`}
              onMouseEnter={() => box && !isWall && onHoverBox(box)}
              onMouseLeave={() => onHoverBox(null)}
              onClick={() => onCellClick && onCellClick(pos)}
            >
              {/* Target Marker */}
              {target && !box && !isPlayer && (
                 <div className="opacity-20 pointer-events-none text-stone-900 dark:text-stone-100">
                    {target.requiredKind ? <KindRenderer kind={target.requiredKind} small /> : <Flag size={16} />}
                 </div>
              )}
              
              {/* Box (including Wall) */}
              {box && (
                <div className={`
                  absolute inset-0 flex items-center justify-center z-10 transition-all transform duration-200
                  ${isWall ? '' : 'inset-1 rounded shadow-md border cursor-help'} 
                  ${!isWall && isBoxHovered ? 'scale-110 ring-2 ring-blue-300 z-20' : ''}
                  ${!isWall && !isBoxHovered ? 'hover:scale-105' : ''}
                  ${onCellClick && !isWall ? 'pointer-events-none' : '' /* Allow click through box in editor */}
                `}>
                   <KindRenderer kind={box.kind} />
                </div>
              )}

              {/* Player */}
              {isPlayer && (
                <div className="absolute inset-0 flex items-center justify-center z-20 text-stone-900 dark:text-stone-100 animate-pulse pointer-events-none">
                  <User size={24} strokeWidth={2.5} />
                </div>
              )}
            </div>
          );
        })}
      </div>
    </div>
  );
};
