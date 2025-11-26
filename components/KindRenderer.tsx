
import React from 'react';
import { Kind } from '../types';

interface Props {
  kind: Kind;
  className?: string;
  small?: boolean;
}

const getColorClasses = (kind: Kind): string => {
  switch (kind.type) {
    case 'Atom': return 'bg-emerald-50 border-emerald-300 text-emerald-900 dark:bg-emerald-900/30 dark:border-emerald-800 dark:text-emerald-200';
    case 'Pi1':
    case 'Pi2': return 'bg-indigo-50 border-indigo-300 text-indigo-900 dark:bg-indigo-900/30 dark:border-indigo-800 dark:text-indigo-200';
    case 'Neg': return 'bg-rose-50 border-rose-300 text-rose-900 dark:bg-rose-900/30 dark:border-rose-800 dark:text-rose-200';
    case 'And': return 'bg-amber-50 border-amber-300 text-amber-900 dark:bg-amber-900/30 dark:border-amber-800 dark:text-amber-200';
    case 'Implication': return 'bg-violet-50 border-violet-300 text-violet-900 dark:bg-violet-900/30 dark:border-violet-800 dark:text-violet-200';
    case 'Wall': return 'bg-stone-700 border-stone-800 text-stone-500 dark:bg-stone-800 dark:border-stone-950 dark:text-stone-600';
    default: return 'bg-gray-100 border-gray-300 dark:bg-stone-800 dark:border-stone-700';
  }
};

export const KindRenderer: React.FC<Props> = ({ kind, className = '', small = false }) => {
  const baseClass = `flex items-center justify-center font-serif transition-colors duration-300 ${className}`;
  const colors = getColorClasses(kind);

  if (kind.type === 'Wall') {
    return <div className={`w-full h-full ${colors} rounded-sm shadow-inner`} />;
  }
  
  switch (kind.type) {
    case 'Atom':
      const isPlaceholder = kind.name === '?' || kind.name === ' ';
      if (isPlaceholder && small) return null; // Don't render empty atom in small nested views if unnecessary
      return (
        <div className={`${baseClass} rounded-full border-2 ${colors} ${small ? 'w-6 h-6 text-xs' : 'w-10 h-10 text-lg shadow-sm'}`}>
          {kind.name}
        </div>
      );
    case 'Pi1':
      return <div className={`${baseClass} font-bold ${colors} rounded border ${small ? 'px-1 text-sm' : 'p-2 text-xl rounded-md'}`}>π₁</div>;
    case 'Pi2':
      return <div className={`${baseClass} font-bold ${colors} rounded border ${small ? 'px-1 text-sm' : 'p-2 text-xl rounded-md'}`}>π₂</div>;
    case 'Neg':
      const innerIsPlaceholder = kind.inner?.type === 'Atom' && (kind.inner.name === '?' || kind.inner.name === ' ');
      return (
        <div className={`flex items-center gap-0.5 ${colors} border rounded px-1 ${small ? 'text-xs' : 'p-1'}`}>
          <span className="font-serif">¬</span>
          {!innerIsPlaceholder && <KindRenderer kind={kind.inner!} small={true} />}
          {innerIsPlaceholder && !small && <span className="opacity-50 text-sm">?</span>}
        </div>
      );
    case 'And':
      if (small) return <div className={`text-xs px-1 rounded border ${colors}`}>∧</div>;
      return (
        <div className={`flex items-center gap-1 p-1 border rounded shadow-sm ${colors} ${className}`}>
            <KindRenderer kind={kind.left!} small={true} />
            <span className="text-xs opacity-60">∧</span>
            <KindRenderer kind={kind.right!} small={true} />
        </div>
      );
    case 'Implication':
      if (small) return <div className={`text-xs px-1 rounded border ${colors}`}>→</div>;
      return (
        <div className={`flex items-center gap-1 p-1 border rounded shadow-sm ${colors} ${className}`}>
            <KindRenderer kind={kind.left!} small={true} />
            <span className="text-xs opacity-60">→</span>
            <KindRenderer kind={kind.right!} small={true} />
        </div>
      );
    default:
      return null;
  }
};
