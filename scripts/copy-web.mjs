// Copies the static game into dist/, the folder Tauri embeds in the app.
// The web files stay at the repository root so the plain static server keeps working.
import { cpSync, mkdirSync, rmSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const dist = join(root, 'dist');
const files = ['index.html', 'app.js', 'style.css', 'puzzles.js'];

rmSync(dist, { recursive: true, force: true });
mkdirSync(dist);
for (const f of files) cpSync(join(root, f), join(dist, f));
console.log(`dist/ <- ${files.join(', ')}`);
