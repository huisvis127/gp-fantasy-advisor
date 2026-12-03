// Synthetic data using the public official client's playerid/finalfx and
// player_swap_details contracts. No authenticated account data is included.
module.exports = function withRosterSwaps(scenario) {
  const copy = structuredClone(scenario);
  for (const [route, response] of Object.entries(copy.rosterResponses)) {
    if (!route.endsWith('/1/9')) continue;
    const picks = response.Data.Value.userTeam.map(row => ({ id: row.playerId }));
    const teamno = route.includes('/guid-b/') ? 2 : route.includes('/guid-c/') ? 3 : 1;
    // Historical starting picks are metadata, never additional active picks.
    const row = {teamno, playerid: picks, gd_initial_team: [999, 998]};
    if (route.includes('/guid-a/')) {
      row.playerid.push({id: 108});
      Object.assign(row, {boosterid: 3, finalfxoldplayerid: 102, finalfxnewplayerid: 108});
    }
    if (route.includes('/guid-b/')) {
      row.playerid.push({id: 109});
      row.player_swap_details = [{swapped_out_player: 103, swapped_in_player: 109, race_category: 'Q'}];
    }
    response.Data.Value.userTeam = [row];
  }
  return copy;
};
