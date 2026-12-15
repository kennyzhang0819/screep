import { Application, Graphics } from 'pixi.js';
import { createSim, step, TICK_HZ } from './sim.ts';
import './style.css';

for (const ev of ['contextmenu', 'dragstart', 'selectstart'] as const) {
  window.addEventListener(ev, (e) => e.preventDefault());
}

const app = new Application();
await app.init({ resizeTo: window, background: '#14121f', antialias: true });
document.getElementById('app')!.appendChild(app.canvas);

const sim = createSim();
const bed = new Graphics().roundRect(-40, -25, 80, 50, 10).fill('#6b5ca5');
app.stage.addChild(bed);

let acc = 0;
app.ticker.add((t) => {
  acc += t.deltaMS / 1000;
  while (acc >= 1 / TICK_HZ) { step(sim); acc -= 1 / TICK_HZ; }
  bed.position.set(app.screen.width / 2, app.screen.height / 2);
});
