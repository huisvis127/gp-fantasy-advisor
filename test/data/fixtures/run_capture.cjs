const { capture } = require('../capture_league_limit_test.cjs');
const base = require('./four_team_league.cjs');
const scenario = process.argv.includes('--swaps') ? require('./with_roster_swaps.cjs')(base) : base;
const names = ['Equipo propio', 'Rival A', 'Rival B', 'Rival C'];
const guids = ['self', 'guid-a', 'guid-b', 'guid-c'];
const points = [70, 0, -5, 99];
scenario.boardRows = scenario.boardRows.map((row, index) => ({...row, teamName: names[index]}));
scenario.historyRows = scenario.boardRows.map((row, index) => ({
  ...row, userGuid: guids[index], gdPoints: points[index],
}));

capture(scenario).then(({ posted }) => {
  process.stdout.write(JSON.stringify(posted));
}).catch((error) => {
  process.stderr.write(error.stack);
  process.exitCode = 1;
});
