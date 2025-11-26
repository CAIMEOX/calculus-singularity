
import React, { useState, useEffect } from 'react';
import { Level, GameModel, Position, Kind, KF, Tool } from '../types';
import { GameCanvas } from './GameCanvas';
import { EditorToolbar } from './editor/EditorToolbar';
import { EditorSidebar } from './editor/EditorSidebar';
import { resizeLevel, insertGrid, deleteGrid, updateCell } from '../editorLogic';

interface Props {
  initialLevel: Level;
  onPlayLevel: (level: Level) => void;
  onExit: () => void;
}

export const LevelEditor: React.FC<Props> = ({ initialLevel, onPlayLevel, onExit }) => {
  const [level, setLevel] = useState<Level>(initialLevel);
  const [tool, setTool] = useState<Tool>('WALL');
  
  // Box Builder State
  const [builderType, setBuilderType] = useState<'Atom' | 'Pi1' | 'Pi2' | 'And' | 'Impl' | 'Neg'>('Atom');
  const [atomName, setAtomName] = useState('A');
  const [selectedKind, setSelectedKind] = useState<Kind>(KF.Atom('A'));

  // Sync selectedKind
  useEffect(() => {
    let kind: Kind;
    switch(builderType) {
        case 'Atom': kind = KF.Atom(atomName || '?'); break;
        case 'Pi1': kind = KF.Pi1(); break;
        case 'Pi2': kind = KF.Pi2(); break;
        case 'And': kind = KF.And(KF.Atom('A'), KF.Atom('B')); break;
        case 'Impl': kind = KF.Impl(KF.Atom('P'), KF.Atom('Q')); break;
        case 'Neg': kind = KF.Neg(KF.Atom('A')); break;
        default: kind = KF.Atom('A');
    }
    setSelectedKind(kind);
  }, [builderType, atomName]);

  const updateLevel = (updates: Partial<Level>) => {
    setLevel(prev => ({ ...prev, ...updates }));
  };

  // Logic Wrappers
  const handleResize = (dim: 'width' | 'height', val: number) => setLevel(prev => resizeLevel(prev, dim, val));
  const handleInsert = (axis: 'X' | 'Y', offset: number) => setLevel(prev => insertGrid(prev, axis, offset));
  const handleDelete = (axis: 'X' | 'Y') => setLevel(prev => deleteGrid(prev, axis));
  const handleCellClick = (pos: Position) => setLevel(prev => updateCell(prev, pos, tool, selectedKind));

  // IO Handlers
  const handleExport = () => {
      const data = JSON.stringify(level, null, 2);
      const blob = new Blob([data], { type: 'application/json' });
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = `${level.name.replace(/\s+/g, '_').toLowerCase()}.json`;
      a.click();
      URL.revokeObjectURL(url);
  };

  const handleImport = (e: React.ChangeEvent<HTMLInputElement>) => {
      const file = e.target.files?.[0];
      if (!file) return;
      const reader = new FileReader();
      reader.onload = (evt) => {
          try {
              const loaded = JSON.parse(evt.target?.result as string);
              if (loaded && loaded.width && loaded.height) setLevel(loaded);
              else alert("Invalid level format");
          } catch (err) { alert("Failed to parse JSON"); }
      };
      reader.readAsText(file);
  };

  const previewModel: GameModel = {
    ...level,
    levelId: level.id,
    player: level.playerStart,
    moveCount: 0,
    inputHistory: [],
    history: [],
    backups: [],
    isSolved: false,
  };

  return (
    <div className="flex flex-col h-screen bg-stone-100 dark:bg-stone-950 transition-colors duration-300">
      <EditorToolbar 
        level={level}
        tool={tool}
        setTool={setTool}
        onExit={onExit}
        onPlay={() => onPlayLevel(level)}
        onExport={handleExport}
        onImport={handleImport}
      />
      
      <div className="flex flex-1 overflow-hidden">
        {/* Center Canvas */}
        <div className="flex-1 overflow-auto bg-stone-200/50 dark:bg-stone-900/50 p-8 flex items-center justify-center relative transition-colors duration-300">
           <div className="bg-white dark:bg-stone-800 p-1 rounded shadow-sm w-full max-w-[600px] transition-colors duration-300">
             <GameCanvas 
                model={previewModel} 
                hoveredBox={null} 
                onHoverBox={() => {}} 
                onCellClick={handleCellClick}
             />
           </div>
           <div className="absolute bottom-4 left-1/2 -translate-x-1/2 text-stone-400 dark:text-stone-500 text-xs bg-white/80 dark:bg-stone-800/80 px-3 py-1 rounded-full shadow-sm backdrop-blur-sm pointer-events-none transition-colors duration-300">
              Position: {level.playerStart.x}, {level.playerStart.y}
           </div>
        </div>

        {/* Right Sidebar */}
        <EditorSidebar 
           level={level}
           updateLevel={updateLevel}
           onResize={handleResize}
           onInsert={handleInsert}
           onDelete={handleDelete}
           tool={tool}
           builderType={builderType}
           setBuilderType={setBuilderType}
           atomName={atomName}
           setAtomName={setAtomName}
           selectedKind={selectedKind}
        />
      </div>
    </div>
  );
};
