// Build the packaged, public-only archive offline. No league or account fields.
import { readFile, writeFile } from 'node:fs/promises';
const days = [];
for (let gp = 1; gp <= 23; gp++) {
  const file = 'datos/fantasy/2026/raw/jornadas/' + String(gp).padStart(2, '0') + '.json';
  const feed = JSON.parse(await readFile(file, 'utf8'));
  const rows = feed.Data.Value.filter(r => Number(r.IsActive) === 1);
  if (rows.length !== 33 || new Set(rows.map(r => r.PlayerId)).size !== 33)
    throw Error('Parrilla incompleta en GP ' + gp);
  days.push(rows.map(r => [r.PlayerId, r.Skill, r.FUllName, r.TeamName,
    r.Value, r.GamedayPoints]));
}
await writeFile('assets/fantasy_2026.json', JSON.stringify(days) + '\n');
