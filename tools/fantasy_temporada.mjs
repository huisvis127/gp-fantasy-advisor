#!/usr/bin/env node
// Descarga los datos públicos de una temporada de F1 Fantasy y los resume en
// CSV para sacar datos curiosos. Solo usa los feeds públicos que lee la web
// oficial (sin login). Ver datos/fantasy/LEEME.md.
//
//   node tools/fantasy_temporada.mjs --liga <id-de-tu-liga>
//   node tools/fantasy_temporada.mjs --liga <id-de-tu-liga> --salida datos/fantasy
//
// Crea <salida>/<temporada>/raw (JSON tal cual) y <salida>/<temporada>/csv.
// Se puede repetir: vuelve a descargarlo todo y sobrescribe.
// Los datos de la liga (nombres e ids de otros mánagers) quedan fuera de git.

import { mkdir, writeFile } from 'node:fs/promises';
import { join } from 'node:path';

const BASE = 'https://fantasy.formula1.com/feeds';
const args = Object.fromEntries(
  process.argv
    .slice(2)
    .reduce((acc, arg, i, all) => {
      if (arg.startsWith('--')) acc.push([arg.slice(2), all[i + 1]]);
      return acc;
    }, []),
);
const leagueId = args.liga ?? null;
const outRoot = args.salida ?? 'datos/fantasy';

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let requests = 0;
async function getJson(path, { optional = false } = {}) {
  const url = `${BASE}/${path}${path.includes('?') ? '&' : '?'}buster=${Date.now()}`;
  for (let attempt = 1; attempt <= 3; attempt++) {
    requests++;
    try {
      const res = await fetch(url, { headers: { 'User-Agent': 'Mozilla/5.0' } });
      if (res.status === 403 || res.status === 404) {
        if (optional) return null;
        throw new Error(`HTTP ${res.status} en ${path}`);
      }
      if (!res.ok) throw new Error(`HTTP ${res.status} en ${path}`);
      const json = await res.json();
      await sleep(150);
      return json;
    } catch (error) {
      if (attempt === 3) {
        if (optional) return null;
        throw error;
      }
      await sleep(1500 * attempt);
    }
  }
}

const num = (v) => {
  const n = Number(v);
  return Number.isFinite(n) ? n : '';
};
const score = v => v == null || String(v).trim() === '' ? '' : num(v);
const csvCell = (v) => {
  const s = v === null || v === undefined ? '' : String(v);
  return /[",\n;]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
};
const toCsv = (rows, columns) =>
  [columns.join(','), ...rows.map((r) => columns.map((c) => csvCell(r[c])).join(','))].join('\n') +
  '\n';
const decode = (s) => {
  try {
    return decodeURIComponent(String(s ?? '').replace(/\+/g, ' '));
  } catch {
    return String(s ?? '');
  }
};

async function main() {
  // 1. Calendario: temporada, torneo y jornadas.
  const schedule = await getJson('v2/schedule/raceday_en.json');
  const fixtures = schedule?.Data?.fixtures ?? [];
  if (!fixtures.length) throw new Error('El calendario no trae jornadas');
  const season = Number(fixtures[0].Season) || new Date().getFullYear();
  const tourId = fixtures[0].TourId;
  const lastLocked = fixtures.filter((f) => Number(f.GDIsLocked) === 1);
  const lastDay = Math.max(...lastLocked.map((f) => Number(f.GamedayId)), 0);
  const gpName = {};
  for (const f of fixtures) gpName[f.GamedayId] ??= f.MeetingName;

  const dir = join(outRoot, String(season));
  const raw = join(dir, 'raw');
  const csv = join(dir, 'csv');
  for (const d of [raw, join(raw, 'jornadas'), join(raw, 'pilotos'), join(raw, 'liga'), csv]) {
    await mkdir(d, { recursive: true });
  }
  const save = (file, data) => writeFile(join(raw, file), JSON.stringify(data, null, 1));
  await save('calendario.json', schedule);
  console.log(`Temporada ${season}, torneo ${tourId}, jornadas cerradas: ${lastDay}`);

  // 2. Catálogo de cada jornada: precio, puntos y % de selección.
  const assetRows = [];
  const playerIds = new Set();
  for (let gd = 1; gd <= lastDay; gd++) {
    const feed = await getJson(`drivers/${gd}_en.json`);
    await save(`jornadas/${String(gd).padStart(2, '0')}.json`, feed);
    for (const a of feed?.Data?.Value ?? []) {
      playerIds.add(a.PlayerId);
      const extra = a.AdditionalStats ?? {};
      assetRows.push({
        temporada: season,
        jornada: gd,
        gp: gpName[gd],
        tipo: a.PositionName === 'CONSTRUCTOR' ? 'constructor' : 'piloto',
        id: a.PlayerId,
        nombre: a.FUllName || a.DisplayName,
        equipo: a.TeamName || a.FUllName || a.DisplayName,
        activo: Number(a.IsActive) === 1 ? 1 : 0,
        precio: num(a.Value),
        precio_anterior: num(a.OldPlayerValue),
        puntos_gp: score(a.GamedayPoints),
        puntos_clasificacion: num(a.QualifyingPoints),
        puntos_sprint: num(a.SprintPoints),
        puntos_carrera: num(a.RacePoints),
        puntos_sin_negativos: num(a.NoNegativePoints),
        puntos_acumulados: num(a.OverallPpints),
        seleccion_pct: num(a.SelectedPercentage),
        capitan_pct: num(a.CaptainSelectedPercentage),
        adelantamientos_pts: num(extra.overtaking_pts),
        dnf_pts: num(extra.total_dnf_dq_pts),
        dotd_pts: num(extra.dotd_pts),
        vuelta_rapida_pts: num(extra.fastest_lap_pts),
        valor_por_millon: num(extra.value_for_money),
      });
    }
    process.stdout.write(`\rJornadas: ${gd}/${lastDay}`);
  }
  console.log();
  await writeFile(
    join(csv, 'precios_y_puntos_por_gp.csv'),
    toCsv(assetRows, Object.keys(assetRows[0] ?? { temporada: '' })),
  );

  // 3. Ficha de cada piloto y constructor: desglose de puntos por jornada.
  const breakdown = [];
  const names = Object.fromEntries(assetRows.map((r) => [r.id, r.nombre]));
  let done = 0;
  for (const id of playerIds) {
    const stats = await getJson(`popup/playerstats_${id}.json`, { optional: true });
    done++;
    process.stdout.write(`\rFichas: ${done}/${playerIds.size}`);
    if (!stats) continue;
    await save(`pilotos/${id}.json`, stats);
    for (const gd of stats?.Value?.GamedayWiseStats ?? []) {
      for (const s of gd.StatsWise ?? []) {
        if (s.Event === 'Total') continue;
        breakdown.push({
          jornada: gd.GamedayId,
          gp: gpName[gd.GamedayId],
          id,
          nombre: names[id],
          evento: String(s.Event).trim(),
          frecuencia: s.Frequency,
          puntos: num(s.Value),
        });
      }
    }
  }
  console.log();
  await writeFile(
    join(csv, 'desglose_puntos_por_gp.csv'),
    toCsv(breakdown, ['jornada', 'gp', 'id', 'nombre', 'evento', 'frecuencia', 'puntos']),
  );

  // 4. Estadísticas de temporada y resumen de fin de temporada.
  for (const [file, path] of [
    ['estadisticas_pilotos.json', `statistics/drivers_${tourId}.json`],
    ['estadisticas_constructores.json', `statistics/constructors_${tourId}.json`],
    ['fin_de_temporada.json', `eos/generic-card-${tourId}.json`],
    ['boosters.json', 'booster/boosters.json'],
    ['limites.json', 'limits/constraints.json'],
  ]) {
    const data = await getJson(path, { optional: true });
    if (data) await save(file, data);
  }

  // 5. Resumen por piloto/constructor en toda la temporada.
  const byAsset = new Map();
  for (const r of assetRows) {
    if (!byAsset.has(r.id)) byAsset.set(r.id, []);
    byAsset.get(r.id).push(r);
  }
  const summary = [...byAsset.values()].map((rows) => {
    rows.sort((a, b) => a.jornada - b.jornada);
    const played = rows.filter((r) => r.puntos_gp !== '' && r.activo === 1);
    const pts = played.map((r) => r.puntos_gp);
    const best = played.reduce((m, r) => (m && m.puntos_gp >= r.puntos_gp ? m : r), null);
    const worst = played.reduce((m, r) => (m && m.puntos_gp <= r.puntos_gp ? m : r), null);
    const active = rows.filter(r => r.activo === 1);
    const first = active[0] ?? rows[0];
    const last = active.at(-1) ?? rows.at(-1);
    const total = pts.reduce((a, b) => a + b, 0);
    return {
      tipo: first.tipo,
      id: first.id,
      nombre: last.nombre,
      equipo: last.equipo,
      gp_con_puntos: played.length,
      puntos_total: total,
      media_por_gp: played.length ? +(total / played.length).toFixed(1) : '',
      mejor_gp: best ? `${best.gp} (${best.puntos_gp})` : '',
      peor_gp: worst ? `${worst.gp} (${worst.puntos_gp})` : '',
      precio_inicial: first.precio_anterior || first.precio,
      precio_final: last.precio,
      cambio_precio: +((last.precio || 0) - (first.precio_anterior || first.precio || 0)).toFixed(1),
      puntos_por_millon: last.precio ? +(total / last.precio).toFixed(1) : '',
      seleccion_media_pct: active.length ? +(active.reduce((a, r) => a + (r.seleccion_pct || 0), 0) / active.length).toFixed(1) : '',
      capitan_medio_pct: active.length ? +(active.reduce((a, r) => a + (r.capitan_pct || 0), 0) / active.length).toFixed(1) : '',
    };
  });
  summary.sort((a, b) => b.puntos_total - a.puntos_total);
  await writeFile(join(csv, 'resumen_temporada.csv'), toCsv(summary, Object.keys(summary[0])));

  // 6. Tu liga privada: tabla de cada GP con la alineación de cada equipo.
  if (leagueId) {
    const overall = await getJson(`leaderboard/privateleague/list_1_${leagueId}_0_1.json`);
    await save('liga/general.json', overall);
    await save('liga/liga.json', { liga: leagueId });
    const leagueRows = [];
    const lineupRows = [];
    for (let gd = 1; gd <= lastDay; gd++) {
      const board = await getJson(`leaderboard/privateleague/list_2_${leagueId}_${gd}_1.json`, {
        optional: true,
      });
      if (!board) continue;
      await save(`liga/${String(gd).padStart(2, '0')}.json`, board);
      for (const r of board?.Value?.leaderboard ?? []) {
        const team = decode(r.team_name);
        const entry = r.team_id ?? r.teamid ?? r.entry_id ?? r.entryid;
        const owner = r.user_guid ?? r.userguid ?? r.yuserguid ?? r.user_id ?? r.social_id;
        const number = r.team_no ?? r.teamno;
        const identity = String(entry ?? '').trim() ? ['entry', String(entry)]
          : String(owner ?? '').trim() && number != null ? ['owner', String(owner), String(number)] : null;
        leagueRows.push({
          key: identity && JSON.stringify(identity),
          jornada: gd,
          gp: gpName[gd],
          equipo: team,
          numero_equipo: number,
          puesto_gp: r.cur_rank,
          puntos_gp: score(r.cur_points),
        });
        for (const id of r.user_team ?? []) {
          lineupRows.push({ jornada: gd, gp: gpName[gd], equipo: team, id, elegido: names[id] ?? id });
        }
      }
    }
    // Acumulado y puesto en la general tras cada GP.
    const totals = new Map();
    for (let gd = 1; gd <= lastDay; gd++) {
      const rows = leagueRows.filter((r) => r.jornada === gd);
      const seen = new Set();
      const duplicates = new Set();
      for (const {key} of rows) {
        if (seen.has(key)) duplicates.add(key);
        seen.add(key);
      }
      for (const r of rows) {
        if (!r.key || duplicates.has(r.key) || r.puntos_gp === '') {
          r.estado = 'identidad o puntos sin confirmar';
          continue;
        }
        r.acumulado = (totals.get(r.key) ?? 0) + r.puntos_gp;
        totals.set(r.key, r.acumulado);
      }
      rows.filter(r => r.acumulado != null)
        .sort((a, b) => b.acumulado - a.acumulado)
        .forEach((r, i) => (r.puesto_general = i + 1));
    }
    await writeFile(
      join(csv, 'liga_por_gp.csv'),
      toCsv(leagueRows, ['jornada', 'gp', 'equipo', 'numero_equipo', 'puesto_gp', 'puntos_gp', 'acumulado', 'puesto_general', 'estado']),
    );
    await writeFile(join(csv, 'liga_alineaciones.csv'), toCsv(lineupRows, ['jornada', 'gp', 'equipo', 'id', 'elegido']));
  }

  await writeFile(
    join(dir, 'descarga.json'),
    JSON.stringify({ temporada: season, torneo: tourId, jornadas: lastDay, liga: Boolean(leagueId), descargado: new Date().toISOString(), peticiones: requests }, null, 2),
  );
  console.log(`Listo: ${dir} (${requests} peticiones)`);
}

main().catch((error) => {
  console.error(`\nError: ${error.message}`);
  process.exitCode = 1;
});
