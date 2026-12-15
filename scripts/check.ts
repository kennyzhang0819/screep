import { createSim, step, TICK_HZ } from '../src/sim.ts';

const sim = createSim();
for (let i = 0; i < TICK_HZ * 10; i++) step(sim);
if (sim.tick !== TICK_HZ * 10) throw new Error('sim tick mismatch');
console.log('check ok');
