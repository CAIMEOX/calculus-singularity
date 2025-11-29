import React from "react";
import { Level, Kind, Tool, Dim } from "../../types";
import { KindRenderer } from "../KindRenderer";
import { ArrowUp, ArrowDown, ArrowLeft, ArrowRight, X } from "lucide-react";
import { mkX, mkY } from "../../types";

interface Props {
  level: Level;
  updateLevel: (updates: Partial<Level>) => void;
  onResize: (dim: Dim, val: number) => void;
  onInsert: (axis: Dim, offset: number) => void;
  onDelete: (axis: Dim) => void;
  tool: Tool;
  builderType: string;
  setBuilderType: (t: any) => void;
  atomName: string;
  setAtomName: (n: string) => void;
  selectedKind: Kind;
}

const GridActionButton = ({
  onClick,
  icon: Icon,
  label,
  title,
}: {
  onClick: () => void;
  icon: any;
  label?: string;
  title: string;
}) => (
  <button
    onClick={onClick}
    title={title}
    className="flex items-center justify-center gap-2 p-2 bg-white dark:bg-stone-800 border border-stone-200 dark:border-stone-700 rounded text-stone-700 dark:text-stone-300 hover:bg-stone-50 dark:hover:bg-stone-700 active:bg-stone-100 dark:active:bg-stone-600 transition-colors text-xs font-medium w-full"
  >
    <Icon size={14} />
    {label && <span>{label}</span>}
  </button>
);

export const EditorSidebar: React.FC<Props> = ({
  level,
  updateLevel,
  onResize,
  onInsert,
  onDelete,
  tool,
  builderType,
  setBuilderType,
  atomName,
  setAtomName,
  selectedKind,
}) => {
  return (
    <div className="w-80 bg-white dark:bg-stone-900 border-l border-stone-200 dark:border-stone-800 flex flex-col shadow-xl z-10 overflow-y-auto transition-colors duration-300">
      <div className="p-6 space-y-8">
        {/* Metadata */}
        <div className="space-y-4">
          <h3 className="text-xs font-bold text-stone-400 dark:text-stone-500 uppercase tracking-widest border-b border-stone-100 dark:border-stone-800 pb-2">
            Level Info
          </h3>
          <div className="space-y-3">
            <div>
              <label className="block text-xs font-medium text-stone-500 dark:text-stone-400 mb-1">
                Name
              </label>
              <input
                className="w-full px-3 py-2 text-sm border border-stone-200 dark:border-stone-700 rounded-md focus:ring-2 focus:ring-blue-500 outline-none bg-stone-50 dark:bg-stone-800 focus:bg-white dark:focus:bg-stone-900 transition-colors text-stone-900 dark:text-stone-100"
                value={level.name}
                onChange={(e) => updateLevel({ name: e.target.value })}
                placeholder="Level Name"
              />
            </div>
            <div>
              <label className="block text-xs font-medium text-stone-500 dark:text-stone-400 mb-1">
                Description
              </label>
              <textarea
                className="w-full px-3 py-2 text-sm border border-stone-200 dark:border-stone-700 rounded-md focus:ring-2 focus:ring-blue-500 outline-none h-16 resize-none bg-stone-50 dark:bg-stone-800 focus:bg-white dark:focus:bg-stone-900 transition-colors text-stone-900 dark:text-stone-100"
                value={level.description}
                onChange={(e) => updateLevel({ description: e.target.value })}
                placeholder="Objective..."
              />
            </div>
          </div>
        </div>

        {/* Grid Tools */}
        <div className="space-y-4">
          <h3 className="text-xs font-bold text-stone-400 dark:text-stone-500 uppercase tracking-widest border-b border-stone-100 dark:border-stone-800 pb-2">
            Grid & Player
          </h3>

          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="block text-xs font-medium text-stone-500 dark:text-stone-400 mb-1">
                Width
              </label>
              <input
                type="number"
                className="w-full px-2 py-1 text-sm border border-stone-200 dark:border-stone-700 rounded bg-stone-50 dark:bg-stone-800 text-center text-stone-900 dark:text-stone-100"
                value={level.width}
                onChange={(e) => onResize(mkX(), parseInt(e.target.value))}
              />
            </div>
            <div>
              <label className="block text-xs font-medium text-stone-500 dark:text-stone-400 mb-1">
                Height
              </label>
              <input
                type="number"
                className="w-full px-2 py-1 text-sm border border-stone-200 dark:border-stone-700 rounded bg-stone-50 dark:bg-stone-800 text-center text-stone-900 dark:text-stone-100"
                value={level.height}
                onChange={(e) => onResize(mkY(), parseInt(e.target.value))}
              />
            </div>
          </div>

          <div className="space-y-2">
            <div className="text-[10px] text-stone-400 dark:text-stone-500 font-medium">
              INSERT AT PLAYER
            </div>
            <div className="grid grid-cols-2 gap-1.5">
              <GridActionButton
                onClick={() => onInsert(mkY(), 0)}
                icon={ArrowUp}
                label="Row Above"
                title="Insert Row Above Player"
              />
              <GridActionButton
                onClick={() => onInsert(mkY(), 1)}
                icon={ArrowDown}
                label="Row Below"
                title="Insert Row Below Player"
              />
              <GridActionButton
                onClick={() => onInsert(mkX(), 0)}
                icon={ArrowLeft}
                label="Col Left"
                title="Insert Column Left of Player"
              />
              <GridActionButton
                onClick={() => onInsert(mkX(), 1)}
                icon={ArrowRight}
                label="Col Right"
                title="Insert Column Right of Player"
              />
            </div>
          </div>

          <div className="space-y-2">
            <div className="text-[10px] text-stone-400 dark:text-stone-500 font-medium">
              DELETE AT PLAYER
            </div>
            <div className="grid grid-cols-2 gap-1.5">
              <GridActionButton
                onClick={() => onDelete(mkY())}
                icon={X}
                label="Delete Row"
                title="Delete Player's Row"
              />
              <GridActionButton
                onClick={() => onDelete(mkX())}
                icon={X}
                label="Delete Col"
                title="Delete Player's Column"
              />
            </div>
          </div>
        </div>

        {/* Box Config */}
        <div
          className={`space-y-4 transition-opacity ${
            tool !== Tool.Box? "opacity-50 grayscale" : "opacity-100"
          }`}
        >
          <div className="flex items-center justify-between border-b border-stone-100 dark:border-stone-800 pb-2">
            <h3 className="text-xs font-bold text-stone-400 dark:text-stone-500 uppercase tracking-widest">
              Box Config
            </h3>
            {tool === Tool.Box && (
              <span className="text-[10px] text-amber-600 dark:text-amber-400 font-bold bg-amber-50 dark:bg-amber-900/30 px-2 py-0.5 rounded-full">
                ACTIVE
              </span>
            )}
          </div>

          <div className="space-y-3">
            <select
              className="w-full p-2 text-sm border border-stone-200 dark:border-stone-700 rounded bg-stone-50 dark:bg-stone-800 focus:ring-2 focus:ring-amber-500 outline-none text-stone-900 dark:text-stone-100"
              value={builderType}
              onChange={(e) => setBuilderType(e.target.value as any)}
              disabled={tool !== Tool.Box}
            >
              <option value="Atom">Atom</option>
              <option value="Pi1">Pi1</option>
              <option value="Pi2">Pi2</option>
              <option value="And">And (A,B)</option>
              <option value="Impl">Imp (P,Q)</option>
              <option value="Neg">Neg (A)</option>
            </select>

            {builderType === "Atom" && (
              <div className="flex items-center gap-2">
                <span className="text-stone-500 dark:text-stone-400 text-xs font-medium">
                  Name:
                </span>
                <input
                  className="flex-1 p-1 text-sm border border-stone-200 dark:border-stone-700 rounded font-bold text-center uppercase focus:ring-2 focus:ring-amber-500 outline-none text-stone-900 dark:text-stone-100 bg-white dark:bg-stone-800"
                  value={atomName}
                  maxLength={2}
                  onChange={(e) => setAtomName(e.target.value.toUpperCase())}
                  disabled={tool !== Tool.Box}
                />
              </div>
            )}

            <div className="mt-2 p-4 bg-stone-100 dark:bg-stone-800 border border-stone-200 dark:border-stone-700 flex items-center justify-center min-h-[80px]">
              <KindRenderer kind={selectedKind} />
            </div>
            <p className="text-[10px] text-stone-400 dark:text-stone-500 text-center">
              Select "Box" tool to place this item.
            </p>
          </div>
        </div>
      </div>
    </div>
  );
};
