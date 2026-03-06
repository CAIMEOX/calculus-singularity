import React, { useState, useEffect, useCallback } from "react";
import {
  Level,
  Position,
  Kind,
  KF,
  Tool,
  Dim,
  resetLevel,
  resizeLevel,
  insertGrid,
  deleteGrid,
  updateCell,
  loadLevel,
  saveLevel,
  projectBoardView,
} from "../types";
import { GameCanvas } from "./GameCanvas";
import { EditorToolbar } from "./editor/EditorToolbar";
import { EditorSidebar } from "./editor/EditorSidebar";

interface Props {
  initialLevel: Level;
  onPlayLevel: (level: Level) => void;
  onExit: () => void;
}

export const LevelEditor: React.FC<Props> = ({
  initialLevel,
  onPlayLevel,
  onExit,
}) => {
  const [level, setLevel] = useState<Level>(initialLevel);
  const [history, setHistory] = useState<Level[]>([]);
  const [tool, setTool] = useState<Tool>(Tool.Wall);

  // Box Builder State
  const [builderType, setBuilderType] = useState<
    "Atom" | "Pi1" | "Pi2" | "And" | "Impl" | "Neg"
  >("Atom");
  const [atomName, setAtomName] = useState("A");
  const [selectedKind, setSelectedKind] = useState<Kind>(KF.Atom("A"));

  // Sync selectedKind
  useEffect(() => {
    let kind: Kind;
    switch (builderType) {
      case "Atom":
        kind = KF.Atom(atomName || "?");
        break;
      case "Pi1":
        kind = KF.Pi1();
        break;
      case "Pi2":
        kind = KF.Pi2();
        break;
      case "And":
        kind = KF.And(KF.Atom("A"), KF.Atom("B"));
        break;
      case "Impl":
        kind = KF.Impl(KF.Atom("P"), KF.Atom("Q"));
        break;
      case "Neg":
        kind = KF.Neg(KF.Atom("A"));
        break;
      default:
        kind = KF.Atom("A");
    }
    setSelectedKind(kind);
  }, [builderType, atomName]);

  useEffect(() => {
    setLevel(initialLevel);
    setHistory([]);
  }, [initialLevel]);

  const pushHistory = useCallback((prev: Level) => {
    setHistory((hist) => [prev, ...hist].slice(0, 50));
  }, []);

  const applyChange = useCallback(
    (updater: (prev: Level) => Level) => {
      setLevel((prev) => {
        const next = updater(prev);
        if (next !== prev) {
          pushHistory(prev);
        }
        return next;
      });
    },
    [pushHistory]
  );

  const handleUndo = useCallback(() => {
    setHistory((hist) => {
      if (hist.length === 0) return hist;
      const [latest, ...rest] = hist;
      setLevel(latest);
      return rest;
    });
  }, []);

  useEffect(() => {
    const onKeyDown = (e: KeyboardEvent) => {
      if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === "z") {
        e.preventDefault();
        handleUndo();
      }
    };
    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  }, [handleUndo]);

  const updateLevel = (updates: Partial<Level>) => {
    applyChange((prev) => ({ ...prev, ...updates }));
  };

  // Logic Wrappers
  const handleResize = (dim: Dim, val: number) =>
    applyChange((prev) => resizeLevel(prev, dim, val));
  const handleInsert = (axis: Dim, offset: number) =>
    applyChange((prev) => insertGrid(prev, axis, offset));
  const handleDelete = (axis: Dim) => applyChange((prev) => deleteGrid(prev, axis));
  const handleCellClick = (pos: Position) =>
    applyChange((prev) => updateCell(prev, pos, tool, selectedKind));

  // IO Handlers
  const handleExport = () => {
    const data = saveLevel(level);
    const blob = new Blob([data], { type: "application/json" });
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url;
    a.download = `${level.name.replace(/\s+/g, "_").toLowerCase()}.json`;
    a.click();
    URL.revokeObjectURL(url);
  };

  const handleImport = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    const reader = new FileReader();
    reader.onload = (evt) => {
      try {
        const loaded = loadLevel(evt.target?.result as string);
        console.log("rest", evt.target?.result);
        if (loaded && loaded.width && loaded.height) applyChange(() => loaded);
        else alert("Invalid level format");
      } catch (err) {
        alert("Failed to parse JSON");
      }
    };
    reader.readAsText(file);
  };

  const previewModel = resetLevel(level);
  const previewBoard = projectBoardView(previewModel);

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
        onUndo={handleUndo}
        canUndo={history.length > 0}
      />

      <div className="flex flex-1 overflow-hidden">
        {/* Center Canvas */}
        <div className="flex-1 overflow-auto bg-stone-200/50 dark:bg-stone-900/50 p-8 flex items-center justify-center relative transition-colors duration-300">
          <div className="bg-white dark:bg-stone-800 p-1 rounded shadow-sm w-full max-w-[600px] transition-colors duration-300">
            <GameCanvas
              board={previewBoard}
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
