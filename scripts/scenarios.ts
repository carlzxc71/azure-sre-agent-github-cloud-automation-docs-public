export type Step =
  | { kind: "goto"; path: string }
  | { kind: "fill"; selector: string; value: string }
  | { kind: "click"; selector: string }
  | { kind: "pause"; ms: number };

export type Scenario = {
  name: string;
  description: string;
  steps: Step[];
  totalMs: number;
};

const totalMs = 14000;

const submitWith = (value: string): Step[] => [
  { kind: "fill", selector: "#q", value },
  { kind: "pause", ms: 1000 },
  { kind: "click", selector: "#filter-submit" },
  { kind: "pause", ms: 6000 },
];

const openHome: Step[] = [
  { kind: "goto", path: "/" },
  { kind: "pause", ms: 2000 },
];

export const scenarios: Scenario[] = [
  {
    name: "filter-by-name",
    description: "Open the store list, type a partial name and filter",
    steps: [...openHome, ...submitWith("kaffe")],
    totalMs,
  },
  {
    name: "filter-no-match",
    description: "Open the store list, type a name that matches nothing and filter",
    steps: [...openHome, ...submitWith("pizza")],
    totalMs,
  },
];
