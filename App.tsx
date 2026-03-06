import { useEffect, useState, useCallback } from "react";
import {
  GameModel,
  Box,
  Direction,
  Level,
  ReplayData,
  revBackup,
  kindToTag,
  indexHistory,
  getLevels,
  updateModel,
  resetLevel,
  undo,
  createBackup,
  restoreBackup,
  newLevel as createEmptyLevel,
  jumpToHistory,
  modelLevelId,
  modelMoveCount,
  modelIsSolved,
  modelWidth,
  modelHeight,
  modelPlayer,
  modelBoxes,
  modelTargets,
  modelBackupCount,
  backupTimestamp,
  backupMoveCount,
  backupWidth,
  backupHeight,
  backupPlayer,
  backupBoxes,
} from "./types";

const LEVELS: Level[] = getLevels();
import { GameCanvas } from "./components/GameCanvas";
import { InfoPanel } from "./components/InfoPanel";
import { LevelEditor } from "./components/LevelEditor";
import { ReplayControls } from "./components/ReplayControls";
import { MainMenu } from "./components/MainMenu";
import { X, Clock, Play, Edit } from "lucide-react";

type ViewMode = "MENU" | "PLAY" | "EDIT";

function App() {
  const [viewMode, setViewMode] = useState<ViewMode>("MENU");
  const [gameModel, setGameModel] = useState<GameModel>(() =>
    resetLevel(LEVELS[0])
  );
  const [editorLevel, setEditorLevel] = useState<Level>(createEmptyLevel());

  const [hoveredBox, setHoveredBox] = useState<Box | null>(null);
  const [showBackups, setShowBackups] = useState(false);
  const [darkMode, setDarkMode] = useState(false);

  const [solvedLevels, setSolvedLevels] = useState<Set<number>>(new Set());

  // Replay State
  const [historyIndex, setHistoryIndex] = useState<number | null>(null);
  const [isPlaying, setIsPlaying] = useState(false);
  const liveLevelId = modelLevelId(gameModel);
  const liveMoveCount = modelMoveCount(gameModel);
  const liveIsSolved = modelIsSolved(gameModel);

  // Dark Mode Effect
  useEffect(() => {
    if (darkMode) {
      document.documentElement.classList.add("dark");
    } else {
      document.documentElement.classList.remove("dark");
    }
  }, [darkMode]);

  // Clear viewing history if level changes
  useEffect(() => {
    setHistoryIndex(null);
    setIsPlaying(false);
  }, [liveLevelId]);

  // Track Solved Status
  useEffect(() => {
    if (liveIsSolved) {
      setSolvedLevels((prev) => {
        const newSet = new Set(prev);
        newSet.add(liveLevelId);
        return newSet;
      });
    }
  }, [liveIsSolved, liveLevelId]);

  // Derived state for display
  const getDisplayModel = (): GameModel => {
    if (historyIndex === null || historyIndex >= liveMoveCount) {
      return gameModel;
    }

    return indexHistory(gameModel, historyIndex);
  };

  const displayModel = getDisplayModel();

  // Replay Auto-Play Loop
  useEffect(() => {
    let interval: number;
    if (isPlaying) {
      interval = window.setInterval(() => {
        setHistoryIndex((current) => {
          const max = liveMoveCount;
          const val = current === null ? max : current;
          if (val >= max) {
            setIsPlaying(false);
            return null; // Snap to live
          }
          return val + 1;
        });
      }, 300); // 300ms per step
    }
    return () => clearInterval(interval);
  }, [isPlaying, liveMoveCount]);

  const handleKeyDown = useCallback(
    (e: KeyboardEvent) => {
      if (viewMode !== "PLAY") return;

      if (showBackups) {
        if (e.key === "Escape" || e.key === "b" || e.key === "B") {
          setShowBackups(false);
        }
        return;
      }

      // If reviewing history, any interaction stops playback and snaps to live (unless it's navigation)
      // Actually, let's allow navigation keys if we want, but for movement keys:
      const isMoveKey = [
        "ArrowUp",
        "w",
        "W",
        "ArrowDown",
        "s",
        "S",
        "ArrowLeft",
        "a",
        "A",
        "ArrowRight",
        "d",
        "D",
      ].includes(e.key);

      if (isMoveKey) {
        // Snap to live before processing move, or just process move on live model
        setHistoryIndex(null);
        setIsPlaying(false);
      }

      // Use current LIVE model for logic checks
      if (liveIsSolved && !isMoveKey) return;

      let direction: Direction | null = null;
      switch (e.key) {
        case "ArrowUp":
        case "w":
        case "W":
          direction = Direction.Up;
          break;
        case "ArrowDown":
        case "s":
        case "S":
          direction = Direction.Down;
          break;
        case "ArrowLeft":
        case "a":
        case "A":
          direction = Direction.Left;
          break;
        case "ArrowRight":
        case "d":
        case "D":
          direction = Direction.Right;
          break;
        case "z":
        case "Z":
          setGameModel((prev) => undo(prev));
          return;
        case "r":
        case "R":
          if (!e.ctrlKey && !e.metaKey) {
            const currentLevel = LEVELS.find(
              (l) => l.id === liveLevelId
            );
            if (!currentLevel) {
              setGameModel(resetLevel(editorLevel));
            } else {
              setGameModel(resetLevel(currentLevel));
            }
            setHistoryIndex(null);
            return;
          }
          break;
        case "b":
        case "B":
          setShowBackups(true);
          return;
        case "Escape":
          setViewMode("MENU");
          return;
      }

      if (direction !== null && !liveIsSolved) {
        e.preventDefault();
        setGameModel((prev) => updateModel(prev, direction!));
      }
    },
    [gameModel, liveLevelId, liveIsSolved, showBackups, viewMode, editorLevel]
  );

  useEffect(() => {
    window.addEventListener("keydown", handleKeyDown);
    return () => window.removeEventListener("keydown", handleKeyDown);
  }, [handleKeyDown]);

  const handleLevelSelect = (id: number) => {
    const level = LEVELS.find((l) => l.id === id);
    if (level) {
      setGameModel(resetLevel(level));
      setShowBackups(false);
      setViewMode("PLAY");
    }
  };

  const handleCreateBackup = () => {
    setGameModel((prev) => createBackup(prev, Date.now()));
  };

  const handleRestoreBackup = (timestamp: number) => {
    setGameModel((prev) => restoreBackup(prev, timestamp));
    setShowBackups(false);
    setHistoryIndex(null);
  };

  const handleLoadReplay = (data: ReplayData) => {
    const level = LEVELS.find((l) => l.id === data.levelId);
    const targetLevel =
      level || (editorLevel.id === data.levelId ? editorLevel : null);

    if (!targetLevel) {
      alert(`Cannot load replay: Level ID ${data.levelId} not found.`);
      return;
    }

    let model = resetLevel(targetLevel);
    data.moves.forEach((move) => {
      model = updateModel(model, move);
    });

    setGameModel(model);

    // Auto-start replay view
    setHistoryIndex(0);
    setIsPlaying(true);
    setViewMode("PLAY");
  };

  const handleHistoryRestore = () => {
    if (historyIndex !== null) {
      setGameModel((prev) => jumpToHistory(prev, historyIndex));
      setHistoryIndex(null);
    }
  };

  const switchToEditor = () => {
    const baseLevel = LEVELS.find((l) => l.id === liveLevelId) || editorLevel;
    const currentPlayer = modelPlayer(gameModel);
    const currentBoxes = modelBoxes(gameModel);
    const currentTargets = modelTargets(gameModel);
    const currentLevel: Level = {
      id: liveLevelId > 1000 ? liveLevelId : Date.now(),
      name: baseLevel.name + (liveLevelId <= 1000 ? " (Remix)" : ""),
      description: baseLevel.description,
      width: modelWidth(gameModel),
      height: modelHeight(gameModel),
      playerStart: { ...currentPlayer },
      boxes: currentBoxes.map((b) => ({ ...b, position: { ...b.position } })),
      targets: currentTargets.map((t) => ({
        ...t,
        position: { ...t.position },
      })),
    };

    setEditorLevel(currentLevel);
    setViewMode("EDIT");
  };

  const handlePlayLevel = (level: Level) => {
    setEditorLevel(level);
    setGameModel(resetLevel(level));
    setViewMode("PLAY");
  };

  if (viewMode === "MENU") {
    return (
      <MainMenu
        onSelectLevel={handleLevelSelect}
        onOpenEditor={() => setViewMode("EDIT")}
        solvedLevels={solvedLevels}
      />
    );
  }

  if (viewMode === "EDIT") {
    return (
      <LevelEditor
        initialLevel={editorLevel}
        onPlayLevel={handlePlayLevel}
        onExit={() => setViewMode("MENU")}
      />
    );
  }

  return (
    <div className="min-h-screen bg-stone-100 dark:bg-stone-950 flex items-center justify-center p-4 md:p-8 font-sans transition-colors duration-300">
      <div className="relative max-w-6xl w-full h-[850px] bg-white dark:bg-stone-900 rounded-2xl shadow-2xl overflow-hidden flex flex-col md:flex-row border border-stone-200 dark:border-stone-800">
        {/* Left: Game Area */}
        <div className="flex-1 relative flex flex-col items-center justify-center p-6 bg-stone-100 dark:bg-stone-950/50">
          {modelIsSolved(displayModel) && (
            <div className="absolute top-10 left-1/2 -translate-x-1/2 z-30 bg-emerald-600 text-white px-8 py-3 rounded-full shadow-xl animate-bounce font-serif text-lg flex items-center gap-2">
              <span>Q.E.D.</span>
            </div>
          )}

          <div className="w-full max-w-xl flex flex-col gap-4">
            <div className="aspect-square w-full">
              <GameCanvas
                model={displayModel}
                hoveredBox={hoveredBox}
                onHoverBox={setHoveredBox}
              />
            </div>

            <ReplayControls
              currentStep={historyIndex === null ? liveMoveCount : historyIndex}
              totalSteps={liveMoveCount}
              onStepChange={(step) => {
                setHistoryIndex(step === liveMoveCount ? null : step);
                setIsPlaying(false); // Stop auto-play on manual seek
              }}
              onRestore={handleHistoryRestore}
              isPlaying={isPlaying}
              onTogglePlay={() => setIsPlaying(!isPlaying)}
            />
          </div>

          <div className="mt-6 text-stone-500 dark:text-stone-400 text-sm text-center font-serif italic max-w-md">
            <p className="text-lg text-stone-800 dark:text-stone-200 mb-2">
              {liveLevelId > 1000
                ? liveLevelId
                : LEVELS.find((l) => l.id === liveLevelId)?.name ||
                  editorLevel.name}
            </p>
            <p>
              {liveLevelId > 1000
                ? "Custom Level"
                : LEVELS.find((l) => l.id === liveLevelId)?.description ||
                  editorLevel.description}
            </p>
          </div>
        </div>

        {/* Right: Info & Controls */}
        <div className="w-full md:w-96 flex-shrink-0 z-10 flex flex-col h-full bg-white dark:bg-stone-900 border-l border-stone-200 dark:border-stone-800">
          <InfoPanel
            model={displayModel} // Show info for the viewed state, not just live
            hoveredBox={hoveredBox}
            onHoverBox={setHoveredBox}
            onReset={() => {
              const currentLevel = LEVELS.find((l) => l.id === liveLevelId);
              if (currentLevel) setGameModel(resetLevel(currentLevel));
              else setGameModel(resetLevel(editorLevel));
              setHistoryIndex(null);
            }}
            onUndo={() => {
              setGameModel(undo(gameModel));
              setHistoryIndex(null);
            }}
            onShowBackups={() => setShowBackups(true)}
            onLevelSelect={() => setViewMode("MENU")}
            onLoadReplay={handleLoadReplay}
            allLevels={LEVELS.map((l) => ({ id: l.id, name: l.name }))}
            darkMode={darkMode}
            toggleDarkMode={() => setDarkMode(!darkMode)}
          />
          <div className="p-4 bg-stone-50 dark:bg-stone-900 border-t border-stone-200 dark:border-stone-800 text-center">
            <button
              onClick={switchToEditor}
              className="text-stone-500 dark:text-stone-400 hover:text-stone-800 dark:hover:text-stone-200 text-xs font-bold uppercase tracking-widest flex items-center justify-center gap-2 w-full py-2 hover:bg-stone-100 dark:hover:bg-stone-800 rounded transition-colors"
            >
              <Edit size={14} /> Open Level Editor
            </button>
          </div>
        </div>

        {/* Backup Overlay */}
        {showBackups && (
          <div className="absolute inset-0 z-50 bg-stone-900/40 backdrop-blur-sm flex justify-end transition-opacity duration-300">
            <div className="w-full md:w-[480px] bg-white dark:bg-stone-900 h-full shadow-2xl flex flex-col animate-in slide-in-from-right duration-300">
              <div className="p-6 border-b border-stone-200 dark:border-stone-800 flex items-center justify-between bg-stone-50 dark:bg-stone-900">
                <h2 className="text-2xl font-serif text-stone-800 dark:text-stone-200">
                  Time Machine
                </h2>
                <button
                  onClick={() => setShowBackups(false)}
                  className="p-2 hover:bg-stone-200 dark:hover:bg-stone-800 rounded-full transition-colors"
                >
                  <X size={20} className="text-stone-500 dark:text-stone-400" />
                </button>
              </div>

              <div className="flex-1 overflow-y-auto p-6 space-y-4">
                <div
                  className="p-4 rounded-lg bg-stone-100 dark:bg-stone-800 border-2 border-dashed border-stone-300 dark:border-stone-700 flex flex-col items-center justify-center text-center gap-2 cursor-pointer hover:bg-stone-50 dark:hover:bg-stone-800 hover:border-blue-400 dark:hover:border-blue-500 transition-all group"
                  onClick={handleCreateBackup}
                >
                  <div className="w-12 h-12 rounded-full bg-white dark:bg-stone-700 flex items-center justify-center text-stone-400 group-hover:text-blue-500 shadow-sm">
                    <Clock size={24} />
                  </div>
                  <span className="font-medium text-stone-600 dark:text-stone-300 group-hover:text-blue-600 dark:group-hover:text-blue-400">
                    Create Snapshot
                  </span>
                  <span className="text-xs text-stone-400">
                    Save current state
                  </span>
                </div>

                {modelBackupCount(gameModel) === 0 && (
                  <div className="text-center py-10 text-stone-400 italic font-serif">
                    No snapshots available.
                  </div>
                )}

                {revBackup(gameModel).map((backup) => {
                  const timestamp = backupTimestamp(backup);
                  const width = backupWidth(backup);
                  const height = backupHeight(backup);
                  const player = backupPlayer(backup);
                  const terms = backupBoxes(backup).filter(
                    (b) => kindToTag(b.kind) !== "Wall"
                  );
                  return (
                    <div
                      key={timestamp}
                      className="relative group bg-white dark:bg-stone-800 border border-stone-200 dark:border-stone-700 rounded-lg p-4 shadow-sm hover:shadow-md transition-all flex gap-4 overflow-hidden"
                    >
                      <div className="w-20 h-20 bg-stone-100 dark:bg-stone-900 rounded border border-stone-200 dark:border-stone-700 flex-shrink-0 relative overflow-hidden">
                        {terms.map((b, i) => (
                          <div
                            key={i}
                            className="absolute w-2 h-2 rounded-full bg-stone-800 dark:bg-stone-400 opacity-50"
                            style={{
                              left: `${(b.position.x / width) * 100}%`,
                              top: `${(b.position.y / height) * 100}%`,
                            }}
                          />
                        ))}
                        <div
                          className="absolute w-2 h-2 bg-blue-500 rounded-full"
                          style={{
                            left: `${(player.x / width) * 100}%`,
                            top: `${(player.y / height) * 100}%`,
                          }}
                        />
                      </div>

                      <div className="flex-1 flex flex-col justify-center">
                        <div className="text-sm font-bold text-stone-700 dark:text-stone-200">
                          {new Date(timestamp).toLocaleTimeString()}
                        </div>
                        <div className="text-xs text-stone-500 dark:text-stone-400 mt-1">
                          Moves: {backupMoveCount(backup)} • Terms: {terms.length}
                        </div>
                      </div>

                      <button
                        onClick={() => handleRestoreBackup(timestamp)}
                        className="absolute right-4 top-1/2 -translate-y-1/2 p-2 bg-blue-600 text-white rounded-full shadow opacity-0 group-hover:opacity-100 transition-all hover:bg-blue-700"
                        title="Restore"
                      >
                        <Play size={16} fill="currentColor" />
                      </button>
                    </div>
                  );
                })}
              </div>
            </div>
          </div>
        )}
      </div>
    </div>
  );
}

export default App;
