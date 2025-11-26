
import { Level, Box, KF } from './types';

// Helper to generate wall boxes
const W = (x: number, y: number): Box => ({ id: `w-${x}-${y}`, position: {x, y}, kind: KF.Wall() });

// Helper for Negation Operator (Tool)
const N_OP = (id: string, x: number, y: number): Box => ({
    id, position: {x, y}, kind: KF.Neg(KF.Atom('?'))
});

export const LEVELS: Level[] = [
  {
    id: 1,
    name: "Axiom of Conjunction",
    description: "Push Atom A into Atom B against the wall to form (A ∧ B).",
    width: 6,
    height: 4,
    playerStart: { x: 1, y: 2 },
    boxes: [
        // Walls
        W(0,0),W(1,0),W(2,0),W(3,0),W(4,0),W(5,0),
        W(0,1),W(0,2),W(0,3),
        W(5,1),W(5,2),W(5,3),
        W(1,3),W(2,3),W(3,3),W(4,3),
        
        // Items
        { id: 'b1', position: { x: 2, y: 2 }, kind: KF.Atom('A') },
        { id: 'b2', position: { x: 3, y: 2 }, kind: KF.Atom('B') }
    ],
    targets: [
      { id: 't1', position: { x: 3, y: 2 }, requiredKind: KF.Atom('A') }
    ]
  },
  {
    id: 2,
    name: "Left Projection",
    description: "Use Pi1 (π₁) to extract 'A' from '(A ∧ B)'.",
    width: 7,
    height: 5,
    playerStart: { x: 1, y: 2 },
    boxes: [
        // Walls
        W(0,0),W(1,0),W(2,0),W(3,0),W(4,0),W(5,0),W(6,0),
        W(0,1),W(0,2),W(0,3),W(0,4),
        W(6,1),W(6,2),W(6,3),W(6,4),
        W(1,4),W(2,4),W(3,4),W(4,4),W(5,4),
        W(4,2), // Backstop

        // Items
        { id: 'pi', position: { x: 2, y: 2 }, kind: KF.Pi1() },
        { id: 'pair', position: { x: 3, y: 2 }, kind: KF.And(KF.Atom('A'), KF.Atom('B')) }
    ],
    targets: [
      { id: 't1', position: { x: 3, y: 2 }, requiredKind: KF.Atom('A') }
    ]
  },
  {
    id: 3,
    name: "Modus Ponens",
    description: "Apply A to (A → B) to derive B.",
    width: 6,
    height: 4,
    playerStart: { x: 1, y: 2 },
    boxes: [
        // Walls
        W(0,0),W(1,0),W(2,0),W(3,0),W(4,0),W(5,0),
        W(0,1),W(0,2),W(0,3),
        W(5,1),W(5,2),W(5,3),
        W(1,3),W(2,3),W(3,3),W(4,3),
        W(4,2), // Backstop

        // Items
        { id: 'p', position: { x: 2, y: 2 }, kind: KF.Atom('P') },
        { id: 'imp', position: { x: 3, y: 2 }, kind: KF.Impl(KF.Atom('P'), KF.Atom('Q')) }
    ],
    targets: [
        { id: 'target', position: { x: 3, y: 2 }, requiredKind: KF.Atom('Q') }
    ]
  },
  {
    id: 4,
    name: "Negation Intro",
    description: "Apply the Negation Operator (¬?) to A to form ¬A.",
    width: 6,
    height: 5,
    playerStart: { x: 1, y: 2 },
    boxes: [
        W(0,0),W(1,0),W(2,0),W(3,0),W(4,0),W(5,0),
        W(0,1),W(0,2),W(0,3),W(0,4),
        W(5,1),W(5,2),W(5,3),W(5,4),
        W(1,4),W(2,4),W(3,4),W(4,4),
        W(4,2), // Backstop

        N_OP('neg_op', 2, 2),
        { id: 'a', position: { x: 3, y: 2 }, kind: KF.Atom('A') }
    ],
    targets: [
        { id: 't1', position: { x: 3, y: 2 }, requiredKind: KF.Neg(KF.Atom('A')) }
    ]
  },
  {
    id: 5,
    name: "Double Negation",
    description: "Apply Negation to ¬A to unwrap it back to A (¬¬A ≡ A).",
    width: 7,
    height: 5,
    playerStart: { x: 1, y: 2 },
    boxes: [
        W(0,0),W(1,0),W(2,0),W(3,0),W(4,0),W(5,0),W(6,0),
        W(0,1),W(0,2),W(0,3),W(0,4),
        W(6,1),W(6,2),W(6,3),W(6,4),
        W(1,4),W(2,4),W(3,4),W(4,4),W(5,4),
        W(5,2), // Backstop

        N_OP('neg_op', 2, 2),
        { id: 'neg_a', position: { x: 4, y: 2 }, kind: KF.Neg(KF.Atom('A')) }
    ],
    targets: [
        { id: 't1', position: { x: 4, y: 2 }, requiredKind: KF.Atom('A') }
    ]
  },
  {
    id: 6,
    name: "Hypothetical Syllogism",
    description: "Chain implications: P → Q, then Q → R.",
    width: 8,
    height: 5,
    playerStart: { x: 1, y: 2 },
    boxes: [
        W(0,0),W(1,0),W(2,0),W(3,0),W(4,0),W(5,0),W(6,0),W(7,0),
        W(0,1),W(0,2),W(0,3),W(0,4),
        W(7,1),W(7,2),W(7,3),W(7,4),
        W(1,4),W(2,4),W(3,4),W(4,4),W(5,4),W(6,4),
        W(6,2), // Backstop

        { id: 'p', position: { x: 2, y: 2 }, kind: KF.Atom('P') },
        { id: 'p_q', position: { x: 4, y: 2 }, kind: KF.Impl(KF.Atom('P'), KF.Atom('Q')) },
        { id: 'q_r', position: { x: 5, y: 2 }, kind: KF.Impl(KF.Atom('Q'), KF.Atom('R')) }
    ],
    targets: [
        { id: 't1', position: { x: 5, y: 2 }, requiredKind: KF.Atom('R') }
    ]
  }
];
