export const TICK_HZ = 60;

export interface Sim {
  tick: number;
}

export function createSim(): Sim {
  return { tick: 0 };
}

export function step(sim: Sim): void {
  sim.tick++;
}
