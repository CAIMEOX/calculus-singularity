import React, { useState } from "react";
import {
  GameModel,
  Box,
  kindToString,
  ReplayData,
  kindToTag,
  modelBoxes,
  modelLevelId,
  modelInputHistory,
  modelMoveCount,
  modelIsSolved,
  modelTargets,
  modelHasUndo,
  modelBackupCount,
} from "../types";
import { KindRenderer } from "./KindRenderer";
import {
  RefreshCw,
  ArrowLeft,
  CheckCircle2,
  History,
  Save,
  PlayCircle,
  Settings,
  Moon,
  Sun,
  Home,
} from "lucide-react";

interface Props {
  model: GameModel;
  hoveredBox: Box | null;
  onHoverBox: (box: Box | null) => void;
  onReset: () => void;
  onUndo: () => void;
  onShowBackups: () => void;
  onLevelSelect: (id: number) => void;
  onLoadReplay: (data: ReplayData) => void;
  allLevels: { id: number; name: string }[];
  darkMode: boolean;
  toggleDarkMode: () => void;
}

export const InfoPanel: React.FC<Props> = ({
  model,
  hoveredBox,
  onHoverBox,
  onReset,
  onUndo,
  onShowBackups,
  onLevelSelect,
  onLoadReplay,
  allLevels,
  darkMode,
  toggleDarkMode,
}) => {
  const [showSettings, setShowSettings] = useState(false);
  const levelId = modelLevelId(model);

  // Filter out walls from context view
  const terms = modelBoxes(model).filter((b) => kindToTag(b.kind) !== "Wall");

  const handleExportReplay = () => {
    const data: ReplayData = {
      levelId,
      timestamp: Date.now(),
      moves: modelInputHistory(model),
    };
    const blob = new Blob([JSON.stringify(data, null, 2)], {
      type: "application/json",
    });
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url;
    a.download = `replay_level_${levelId}.json`;
    a.click();
    URL.revokeObjectURL(url);
  };

  const handleImportReplay = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    const reader = new FileReader();
    reader.onload = (evt) => {
      try {
        const data = JSON.parse(evt.target?.result as string) as ReplayData;
        if (data && data.moves && Array.isArray(data.moves)) {
          onLoadReplay(data);
        } else {
          alert("Invalid replay file");
        }
      } catch (err) {
        alert("Failed to parse replay file");
      }
    };
    reader.readAsText(file);
    // Reset input
    e.target.value = "";
  };

  return (
    <div className="flex flex-col h-full bg-white dark:bg-stone-900 w-full max-w-md font-sans text-stone-800 dark:text-stone-200 relative">
      {/* Settings Overlay */}
      {showSettings && (
        <div className="absolute inset-0 z-20 bg-white/95 dark:bg-stone-900/95 backdrop-blur-sm p-6 flex flex-col animate-in fade-in duration-200">
          <div className="flex items-center justify-between mb-8 border-b border-stone-200 dark:border-stone-700 pb-4">
            <h2 className="text-xl font-serif font-bold text-stone-800 dark:text-stone-100">
              Settings
            </h2>
            <button
              onClick={() => setShowSettings(false)}
              className="p-2 hover:bg-stone-100 dark:hover:bg-stone-800 rounded-full transition-colors text-stone-500 dark:text-stone-400"
            >
              Close
            </button>
          </div>

          <div className="space-y-6">
            <div className="flex items-center justify-between p-4 bg-stone-50 dark:bg-stone-800 rounded-lg border border-stone-100 dark:border-stone-700">
              <div className="flex items-center gap-3">
                {darkMode ? (
                  <Moon size={20} className="text-blue-400" />
                ) : (
                  <Sun size={20} className="text-amber-500" />
                )}
                <div>
                  <div className="font-medium text-stone-900 dark:text-stone-100">
                    Dark Mode
                  </div>
                  <div className="text-xs text-stone-500 dark:text-stone-400">
                    Adjust contrast for low light
                  </div>
                </div>
              </div>
              <button
                onClick={toggleDarkMode}
                className={`w-12 h-6 rounded-full p-1 transition-colors duration-300 relative ${
                  darkMode ? "bg-blue-600" : "bg-stone-300"
                }`}
              >
                <div
                  className={`w-4 h-4 bg-white rounded-full shadow-sm transform transition-transform duration-300 ${
                    darkMode ? "translate-x-6" : "translate-x-0"
                  }`}
                />
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Header */}
      <div className="p-6 border-b border-stone-100 dark:border-stone-800 bg-stone-50/50 dark:bg-stone-900/50 space-y-4">
        {/* Top Line: Title & Controls */}
        <div className="flex justify-between items-center">
          <h1 className="text-3xl font-bold text-stone-900 dark:text-stone-100 serif tracking-tight">
            Singularity
          </h1>

          <div className="flex items-center gap-1 bg-stone-200/50 dark:bg-stone-800/50 p-1 rounded-lg">
            <button
              onClick={() => onLevelSelect(0)}
              className="p-2 text-stone-500 hover:text-stone-800 dark:text-stone-400 dark:hover:text-stone-200 hover:bg-white dark:hover:bg-stone-700 rounded-md transition-all"
              title="Back to Menu"
            >
              <Home size={18} />
            </button>
            <div className="w-px h-4 bg-stone-300 dark:bg-stone-700 mx-1"></div>
            <button
              onClick={() => setShowSettings(true)}
              className="p-2 text-stone-500 hover:text-stone-800 dark:text-stone-400 dark:hover:text-stone-200 hover:bg-white dark:hover:bg-stone-700 rounded-md transition-all"
              title="Settings"
            >
              <Settings size={18} />
            </button>
          </div>
        </div>

        {/* Bottom Line: Level Info & Moves */}
        <div className="flex items-end justify-between">
          <div>
            <div className="text-[10px] font-bold text-stone-400 dark:text-stone-500 uppercase tracking-widest mb-0.5">
              Current Level
            </div>
            <div className="flex items-baseline gap-2">
              <span className="font-serif text-xl font-medium text-stone-800 dark:text-stone-200">
                {levelId > 1000 ? "CUSTOM" : levelId}
              </span>
              <span className="text-stone-300 dark:text-stone-700">/</span>
              <span className="font-serif italic text-stone-600 dark:text-stone-400 truncate max-w-[150px]">
                {levelId > 1000
                  ? "Custom Level"
                  : allLevels.find((l) => l.id === levelId)?.name}
              </span>
            </div>
          </div>

          <div className="text-right">
            <div className="text-2xl font-mono font-bold text-stone-800 dark:text-stone-200 leading-none">
              {modelMoveCount(model)}
            </div>
            <div className="text-[10px] text-stone-400 dark:text-stone-500 uppercase tracking-wider mt-1">
              Moves
            </div>
          </div>
        </div>
      </div>

      {/* Info View */}
      <div className="flex-1 overflow-y-auto p-4 space-y-6">
        {/* Context (Boxes) */}
        <div>
          <div className="flex items-center gap-2 mb-3 pb-1 border-b border-stone-200 dark:border-stone-700">
            <h3 className="text-xs font-bold text-stone-500 dark:text-stone-400 uppercase tracking-widest serif">
              Context
            </h3>
            <span className="text-xs text-stone-400 dark:text-stone-500 font-serif italic">
              {terms.length} terms
            </span>
          </div>

          <div className="space-y-1">
            {terms.length === 0 && (
              <div className="text-stone-400 dark:text-stone-500 italic text-sm pl-2 font-serif">
                No terms in context.
              </div>
            )}
            {terms.map((box) => {
              const isHovered = hoveredBox && hoveredBox.id === box.id;
              return (
                <div
                  key={box.id}
                  className={`group flex items-center gap-3 p-2 rounded transition-all duration-200 border cursor-pointer
                    ${
                      isHovered
                        ? "bg-blue-50 dark:bg-blue-900/30 border-blue-200 dark:border-blue-700 shadow-sm translate-x-1"
                        : "bg-transparent border-transparent hover:bg-stone-50 dark:hover:bg-stone-800 hover:border-stone-100 dark:hover:border-stone-700"
                    }`}
                  onMouseEnter={() => onHoverBox(box)}
                  onMouseLeave={() => onHoverBox(null)}
                >
                  <div className="shrink-0 scale-75 origin-left">
                    <KindRenderer kind={box.kind} small />
                  </div>

                  <div className="flex flex-col min-w-0">
                    <div className="flex items-baseline gap-2 text-sm">
                      <span
                        className={`font-mono font-bold text-xs ${
                          isHovered
                            ? "text-blue-700 dark:text-blue-300"
                            : "text-stone-400 dark:text-stone-500"
                        }`}
                      >
                        {box.id.split("-")[0]}
                      </span>
                      <span className="text-stone-300 dark:text-stone-600">
                        :
                      </span>
                      <span className="font-serif font-medium text-stone-800 dark:text-stone-200 truncate">
                        {kindToString(box.kind)}
                      </span>
                    </div>
                  </div>
                </div>
              );
            })}
          </div>
        </div>

        {/* Goal (Targets) */}
        <div>
          <div className="flex items-center gap-2 mb-3 pb-1 border-b border-stone-200 dark:border-stone-700">
            <h3 className="text-xs font-bold text-stone-500 dark:text-stone-400 uppercase tracking-widest serif">
              Goal
            </h3>
          </div>
          <div className="space-y-2">
            {modelIsSolved(model) ? (
              <div className="p-3 bg-emerald-50 dark:bg-emerald-900/20 border border-emerald-100 dark:border-emerald-800 rounded-lg text-emerald-800 dark:text-emerald-400 text-sm font-medium flex items-center gap-2 shadow-sm font-serif">
                <CheckCircle2 size={16} />
                <span>Proof Complete</span>
              </div>
            ) : (
              modelTargets(model).map((target) => (
                <div
                  key={target.id}
                  className="flex items-start gap-3 p-2 pl-3 bg-stone-50/50 dark:bg-stone-800/50 rounded border border-transparent hover:border-stone-100 dark:hover:border-stone-700 transition-colors"
                >
                  <div className="text-stone-400 dark:text-stone-500 font-serif mt-0.5">
                    ⊢
                  </div>
                  <div className="font-serif text-lg leading-tight text-stone-800 dark:text-stone-200">
                    {target.requiredKind
                      ? kindToString(target.requiredKind)
                      : "Any Term"}
                  </div>
                </div>
              ))
            )}
          </div>
        </div>
      </div>

      {/* Footer / Controls */}
      <div className="p-6 bg-stone-50 dark:bg-stone-900 border-t border-stone-200 dark:border-stone-800 space-y-4">
        {/* Playback Controls */}
        <div className="flex gap-2 justify-center mb-2">
          <button
            onClick={handleExportReplay}
            className="flex items-center gap-1 px-3 py-1.5 bg-white dark:bg-stone-800 border border-stone-200 dark:border-stone-700 text-stone-600 dark:text-stone-300 rounded text-xs hover:bg-stone-100 dark:hover:bg-stone-700 transition-colors font-medium"
            title="Export Replay"
          >
            <Save size={14} /> Save Moves
          </button>
          <label
            className="flex items-center gap-1 px-3 py-1.5 bg-white dark:bg-stone-800 border border-stone-200 dark:border-stone-700 text-stone-600 dark:text-stone-300 rounded text-xs hover:bg-stone-100 dark:hover:bg-stone-700 transition-colors cursor-pointer font-medium"
            title="Import Replay"
          >
            <PlayCircle size={14} /> Load Replay
            <input
              type="file"
              className="hidden"
              accept=".json"
              onChange={handleImportReplay}
            />
          </label>
        </div>

        <div className="grid grid-cols-3 gap-2">
          <button
            onClick={onUndo}
            disabled={!modelHasUndo(model)}
            className="flex flex-col items-center justify-center p-2 bg-white dark:bg-stone-800 border border-stone-200 dark:border-stone-700 text-stone-700 dark:text-stone-300 rounded shadow-sm hover:bg-stone-100 dark:hover:bg-stone-700 disabled:opacity-50 transition-all text-xs font-medium"
            title="Undo (Ctrl+Z)"
          >
            <ArrowLeft size={16} className="mb-1 text-stone-500" /> Undo
          </button>

          <button
            onClick={onShowBackups}
            className="flex flex-col items-center justify-center p-2 bg-white dark:bg-stone-800 border border-stone-200 dark:border-stone-700 text-stone-700 dark:text-stone-300 rounded shadow-sm hover:bg-stone-100 dark:hover:bg-stone-700 transition-all text-xs font-medium relative"
            title="Backups (B)"
          >
            {modelBackupCount(model) > 0 && (
              <span className="absolute top-1 right-1 w-2 h-2 bg-blue-500 rounded-full" />
            )}
            <History size={16} className="mb-1 text-stone-500" /> Backup
          </button>

          <button
            onClick={onReset}
            className="flex flex-col items-center justify-center p-2 bg-white dark:bg-stone-800 border border-stone-200 dark:border-stone-700 text-stone-700 dark:text-stone-300 rounded shadow-sm hover:bg-stone-100 dark:hover:bg-stone-700 transition-all text-xs font-medium"
            title="Reset (R)"
          >
            <RefreshCw size={16} className="mb-1 text-stone-500" /> Reset
          </button>
        </div>
      </div>
    </div>
  );
};
