import React from "react";
import { Level, Tool } from "../../types";
import {
  ArrowLeft,
  ArrowUp,
  User,
  Flag,
  Box as BoxIcon,
  Eraser,
  Download,
  Upload,
  Play,
  RotateCcw,
} from "lucide-react";

interface Props {
  level: Level;
  tool: Tool;
  setTool: (t: Tool) => void;
  onExit: () => void;
  onPlay: () => void;
  onExport: () => void;
  onImport: (e: React.ChangeEvent<HTMLInputElement>) => void;
  onUndo: () => void;
  canUndo: boolean;
}

const ToolButton = ({
  active,
  onClick,
  icon: Icon,
  label,
  colorClass,
}: {
  active: boolean;
  onClick: () => void;
  icon: any;
  label: string;
  colorClass: string;
}) => (
  <button
    onClick={onClick}
    className={`flex flex-col items-center justify-center p-2 rounded-lg transition-all min-w-[64px]
      ${
        active
          ? `${colorClass} shadow-md scale-105 font-bold`
          : "bg-white dark:bg-stone-800 text-stone-500 dark:text-stone-400 hover:bg-stone-50 dark:hover:bg-stone-700 border border-transparent hover:border-stone-200 dark:hover:border-stone-600"
      }`}
  >
    <Icon size={20} className="mb-1" />
    <span className="text-[10px] uppercase tracking-wider">{label}</span>
  </button>
);

export const EditorToolbar: React.FC<Props> = ({
  level,
  tool,
  setTool,
  onExit,
  onPlay,
  onExport,
  onImport,
  onUndo,
  canUndo,
}) => {
  return (
    <div className="h-16 bg-white dark:bg-stone-900 border-b border-stone-200 dark:border-stone-800 flex items-center justify-between px-6 shrink-0 shadow-sm z-20 transition-colors duration-300">
      <div className="flex items-center gap-4">
        <button
          onClick={onExit}
          className="flex items-center gap-2 text-stone-500 dark:text-stone-400 hover:text-stone-800 dark:hover:text-stone-200 font-bold text-sm transition-colors"
        >
          <ArrowLeft size={16} /> Back
        </button>
        <div className="h-6 w-px bg-stone-200 dark:bg-stone-800 mx-2"></div>
        <div className="flex items-center gap-2">
          <ToolButton
            active={tool === Tool.Wall}
            onClick={() => setTool(Tool.Wall)}
            icon={ArrowUp}
            label="Wall"
            colorClass="bg-stone-800 text-white"
          />
          <ToolButton
            active={tool === Tool.Player}
            onClick={() => setTool(Tool.Player)}
            icon={User}
            label="Player"
            colorClass="bg-blue-600 text-white"
          />
          <ToolButton
            active={tool === Tool.Target}
            onClick={() => setTool(Tool.Target)}
            icon={Flag}
            label="Target"
            colorClass="bg-emerald-600 text-white"
          />
          <ToolButton
            active={tool === Tool.Box}
            onClick={() => setTool(Tool.Box)}
            icon={BoxIcon}
            label="Box"
            colorClass="bg-amber-600 text-white"
          />
          <ToolButton
            active={tool === Tool.Eraser}
            onClick={() => setTool(Tool.Eraser)}
            icon={Eraser}
            label="Eraser"
            colorClass="bg-rose-600 text-white"
          />
        </div>
      </div>

      <div className="flex items-center gap-2">
        <button
          onClick={onUndo}
          disabled={!canUndo}
          className={`flex items-center gap-2 px-3 py-2 rounded-lg border transition-colors ${
            canUndo
              ? "bg-white dark:bg-stone-800 border-stone-200 dark:border-stone-700 text-stone-700 dark:text-stone-200 hover:bg-stone-50 dark:hover:bg-stone-700"
              : "bg-stone-100 dark:bg-stone-800 border-stone-200 dark:border-stone-700 text-stone-400 cursor-not-allowed"
          }`}
          title="Undo (Ctrl/Cmd + Z)"
        >
          <RotateCcw size={16} />
          <span className="text-xs font-medium uppercase tracking-wide">
            Undo
          </span>
        </button>
        <button
          onClick={onExport}
          className="p-2 text-stone-500 dark:text-stone-400 hover:text-stone-800 dark:hover:text-stone-200 hover:bg-stone-50 dark:hover:bg-stone-800 rounded transition-colors"
          title="Export JSON"
        >
          <Download size={20} />
        </button>
        <label
          className="p-2 text-stone-500 dark:text-stone-400 hover:text-stone-800 dark:hover:text-stone-200 hover:bg-stone-50 dark:hover:bg-stone-800 rounded cursor-pointer transition-colors"
          title="Import JSON"
        >
          <Upload size={20} />
          <input
            type="file"
            className="hidden"
            accept=".json"
            onChange={onImport}
          />
        </label>
        <div className="h-6 w-px bg-stone-200 dark:bg-stone-800 mx-2"></div>
        <button
          onClick={onPlay}
          className="flex items-center gap-2 px-4 py-2 bg-emerald-600 text-white rounded-lg hover:bg-emerald-700 font-medium shadow-sm transition-all hover:scale-105 active:scale-95"
        >
          <Play size={16} fill="currentColor" /> Test Level
        </button>
      </div>
    </div>
  );
};
