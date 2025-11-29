import React from "react";
import { Play, CheckCircle2, Edit, Box } from "lucide-react";
import { getLevels } from "../types";

const LEVELS = getLevels();

interface Props {
  onSelectLevel: (id: number) => void;
  onOpenEditor: () => void;
  solvedLevels: Set<number>;
}

export const MainMenu: React.FC<Props> = ({
  onSelectLevel,
  onOpenEditor,
  solvedLevels,
}) => {
  return (
    <div className="min-h-screen bg-stone-100 dark:bg-stone-950 flex items-center justify-center p-8 transition-colors duration-300 font-sans">
      <div className="w-full max-w-5xl space-y-12">
        {/* Header */}
        <div className="text-center space-y-4 animate-in fade-in slide-in-from-bottom-4 duration-700">
          <h1 className="text-6xl md:text-8xl font-serif font-bold text-stone-900 dark:text-stone-100 tracking-tighter">
            Singularity
          </h1>
          <p className="text-xl md:text-2xl text-stone-500 dark:text-stone-400 font-serif italic max-w-2xl mx-auto">
            "The Sokoban of Reason"
          </p>
          <div className="h-1 w-24 bg-stone-300 dark:bg-stone-700 mx-auto mt-8"></div>
        </div>

        {/* Campaign Section */}
        <div className="space-y-6">
          <div className="flex items-end justify-between border-b border-stone-300 dark:border-stone-800 pb-2">
            <h2 className="text-2xl font-serif text-stone-800 dark:text-stone-200">
              Campaign
            </h2>
            <span className="text-sm font-mono text-stone-500 dark:text-stone-400">
              {solvedLevels.size} / {LEVELS.length} Solved
            </span>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
            {LEVELS.map((level, idx) => {
              const isSolved = solvedLevels.has(level.id);
              // Simple progression: unlock if previous solved or it's the first level
              const isLocked =
                idx > 0 && !solvedLevels.has(LEVELS[idx - 1].id) && !isSolved;

              return (
                <button
                  key={level.id}
                  onClick={() => !isLocked && onSelectLevel(level.id)}
                  disabled={isLocked}
                  className={`group relative text-left p-6 rounded-xl border transition-all duration-300 overflow-hidden
                      ${
                        isLocked
                          ? "bg-stone-200/50 dark:bg-stone-900/50 border-transparent opacity-60 cursor-not-allowed"
                          : "bg-white dark:bg-stone-900 border-stone-200 dark:border-stone-800 hover:border-blue-400 dark:hover:border-blue-600 hover:shadow-lg hover:-translate-y-1"
                      }
                    `}
                >
                  {isSolved && (
                    <div className="absolute top-4 right-4 text-emerald-500 dark:text-emerald-400">
                      <CheckCircle2 size={20} />
                    </div>
                  )}

                  <div className="flex items-start gap-4 mb-4">
                    <div
                      className={`w-12 h-12 rounded-lg flex items-center justify-center text-lg font-serif font-bold transition-colors
                          ${
                            isSolved
                              ? "bg-emerald-100 dark:bg-emerald-900/30 text-emerald-800 dark:text-emerald-300"
                              : isLocked
                              ? "bg-stone-300 dark:bg-stone-800 text-stone-500"
                              : "bg-stone-100 dark:bg-stone-800 text-stone-600 dark:text-stone-300 group-hover:bg-blue-50 dark:group-hover:bg-blue-900/20 group-hover:text-blue-600 dark:group-hover:text-blue-400"
                          }
                       `}
                    >
                      {level.id}
                    </div>
                    <div>
                      <h3
                        className={`font-serif text-xl font-bold mb-1 ${
                          isLocked
                            ? "text-stone-400 dark:text-stone-600"
                            : "text-stone-800 dark:text-stone-100"
                        }`}
                      >
                        {level.name}
                      </h3>
                      {!isLocked && (
                        <div className="flex gap-1">
                          {Array.from({
                            length: Math.min(
                              3,
                              Math.ceil(level.targets.length / 1)
                            ),
                          }).map((_, i) => (
                            <div
                              key={i}
                              className="w-1.5 h-1.5 rounded-full bg-stone-300 dark:bg-stone-700"
                            />
                          ))}
                        </div>
                      )}
                    </div>
                  </div>

                  <p
                    className={`text-sm leading-relaxed ${
                      isLocked
                        ? "text-stone-400 dark:text-stone-600"
                        : "text-stone-500 dark:text-stone-400"
                    }`}
                  >
                    {isLocked
                      ? "Complete previous level to unlock."
                      : level.description}
                  </p>

                  {!isLocked && (
                    <div className="absolute bottom-4 right-4 opacity-0 group-hover:opacity-100 transition-opacity transform translate-x-2 group-hover:translate-x-0">
                      <Play
                        className="text-blue-500"
                        size={20}
                        fill="currentColor"
                      />
                    </div>
                  )}
                </button>
              );
            })}
          </div>
        </div>

        {/* Creative Section */}
        <div className="space-y-6">
          <div className="flex items-end justify-between border-b border-stone-300 dark:border-stone-800 pb-2">
            <h2 className="text-2xl font-serif text-stone-800 dark:text-stone-200">
              Creative
            </h2>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            <button
              onClick={onOpenEditor}
              className="group relative flex items-center gap-6 p-6 bg-stone-900 dark:bg-white text-white dark:text-stone-900 rounded-xl shadow-xl hover:shadow-2xl transition-all hover:-translate-y-1 overflow-hidden"
            >
              <div className="absolute -right-10 -bottom-10 w-40 h-40 bg-white/10 dark:bg-black/5 rounded-full blur-2xl group-hover:scale-150 transition-transform duration-700"></div>

              <div className="w-16 h-16 rounded-full bg-white/20 dark:bg-black/10 flex items-center justify-center shrink-0 backdrop-blur-sm">
                <Edit size={32} />
              </div>
              <div className="text-left z-10">
                <h3 className="text-2xl font-serif font-bold mb-1">
                  Level Editor
                </h3>
                <p className="text-stone-300 dark:text-stone-500 text-sm">
                  Design your own logic puzzles.
                </p>
              </div>
            </button>

            <div className="p-6 rounded-xl border-2 border-dashed border-stone-300 dark:border-stone-800 flex flex-col items-center justify-center text-center text-stone-400 dark:text-stone-500 gap-3 group hover:bg-stone-50 dark:hover:bg-stone-900/50 transition-colors">
              <Box
                size={32}
                className="opacity-50 group-hover:opacity-80 transition-opacity"
              />
              <div>
                <h3 className="font-serif font-bold">Community Levels</h3>
                <p className="text-xs mt-1">Coming Soon</p>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
};
