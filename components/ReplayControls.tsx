import React, { useEffect, useState } from "react";
import {
  Play,
  Pause,
  SkipBack,
  SkipForward,
  RotateCcw,
  GitBranch,
} from "lucide-react";

interface Props {
  currentStep: number;
  totalSteps: number;
  onStepChange: (step: number) => void;
  onRestore: () => void;
  isPlaying: boolean;
  onTogglePlay: () => void;
}

export const ReplayControls: React.FC<Props> = ({
  currentStep,
  totalSteps,
  onStepChange,
  onRestore,
  isPlaying,
  onTogglePlay,
}) => {
  const isHistoryMode = currentStep < totalSteps;

  return (
    <div className="w-full bg-white dark:bg-stone-900 border border-stone-200 dark:border-stone-800 rounded-lg p-3 shadow-sm flex flex-col gap-2 transition-colors duration-300">
      {/* Slider & Counter */}
      <div className="flex items-center gap-3">
        <span className="text-xs font-mono text-stone-400 dark:text-stone-500 w-10 text-right">
          {currentStep}
        </span>

        <div className="relative flex-1 h-6 flex items-center">
          {/* Track Background */}
          <div className="absolute w-full h-1.5 bg-stone-100 dark:bg-stone-700 rounded-full overflow-hidden">
            <div
              className="h-full bg-stone-300 dark:bg-stone-500 transition-all"
              style={{
                width: `${(currentStep / Math.max(1, totalSteps)) * 100}%`,
              }}
            />
          </div>

          {/* Input Range */}
          <input
            type="range"
            min={0}
            max={totalSteps}
            value={currentStep}
            onChange={(e) => onStepChange(parseInt(e.target.value))}
            className="absolute w-full h-full opacity-0 cursor-pointer z-10"
          />

          {/* Thumb Visual (optional, standard browser one usually fine, but custom track helps) */}
          <div
            className="absolute w-3 h-3 bg-stone-600 dark:bg-stone-300 rounded-full shadow pointer-events-none transition-all"
            style={{
              left: `calc(${
                (currentStep / Math.max(1, totalSteps)) * 100
              }% - 6px)`,
            }}
          />
        </div>

        <span className="text-xs font-mono text-stone-400 dark:text-stone-500 w-10">
          {totalSteps}
        </span>
      </div>

      {/* Controls */}
      <div className="flex items-center justify-between">
        <div className="flex items-center gap-1">
          <button
            onClick={() => onStepChange(0)}
            className="p-1.5 text-stone-500 dark:text-stone-400 hover:text-stone-800 dark:hover:text-stone-200 hover:bg-stone-100 dark:hover:bg-stone-800 rounded transition-colors"
            title="Start"
          >
            <SkipBack size={16} />
          </button>
          <button
            onClick={() => onStepChange(Math.max(0, currentStep - 1))}
            className="p-1.5 text-stone-500 dark:text-stone-400 hover:text-stone-800 dark:hover:text-stone-200 hover:bg-stone-100 dark:hover:bg-stone-800 rounded transition-colors"
          >
            <RotateCcw size={14} />
          </button>

          <button
            onClick={onTogglePlay}
            className={`p-1.5 rounded transition-all ${
              isPlaying
                ? "bg-blue-100 dark:bg-blue-900/40 text-blue-600 dark:text-blue-300"
                : "text-stone-600 dark:text-stone-300 hover:bg-stone-100 dark:hover:bg-stone-800"
            }`}
          >
            {isPlaying ? (
              <Pause size={16} fill="currentColor" />
            ) : (
              <Play size={16} fill="currentColor" />
            )}
          </button>

          <button
            onClick={() => onStepChange(Math.min(totalSteps, currentStep + 1))}
            className="p-1.5 text-stone-500 dark:text-stone-400 hover:text-stone-800 dark:hover:text-stone-200 hover:bg-stone-100 dark:hover:bg-stone-800 rounded transition-colors"
          >
            <RotateCcw size={14} className="scale-x-[-1]" />
          </button>
          <button
            onClick={() => onStepChange(totalSteps)}
            className="p-1.5 text-stone-500 dark:text-stone-400 hover:text-stone-800 dark:hover:text-stone-200 hover:bg-stone-100 dark:hover:bg-stone-800 rounded transition-colors"
            title="Live"
          >
            <SkipForward size={16} />
          </button>
        </div>

        {isHistoryMode && (
          <button
            onClick={onRestore}
            className="flex items-center gap-1.5 px-3 py-1 bg-amber-50 dark:bg-amber-900/30 text-amber-700 dark:text-amber-200 border border-amber-200 dark:border-amber-800 rounded-full text-xs font-bold hover:bg-amber-100 dark:hover:bg-amber-800 transition-colors animate-in fade-in zoom-in"
          >
            <GitBranch size={14} />
            <span>Restore Here</span>
          </button>
        )}
      </div>
    </div>
  );
};
