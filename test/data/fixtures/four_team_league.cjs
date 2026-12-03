// Synthetic contract scenario, not a captured response from the user's account.
// Ranking and member payloads deliberately supply different identity fields.
const roster = (ids) => ({ Data: { Value: { userTeam: ids.map((playerId) => ({ playerId })) } } });

module.exports = {
  requestedId: 'four-teams',
  leagues: [{ LeagueId: 'four-teams', LeagueType: 0, TeamCount: 4 }],
  scheduleFixtures: [
    { GamedayId: 1, SessionType: 'Race', MatchStatus: 4, GDStatus: 4, PhaseId: 9 },
    { GamedayId: 2, SessionType: 'Race', GDIsCurrent: 1, MatchStatus: 1, GDStatus: 1, PhaseId: 11 },
  ],
  boardRows: [
    { teamid: 'own-entry', socialId: 'self-social', teamNo: 1, userRank: 3 },
    { teamid: 'entry-a', socialId: 'social-a', teamNo: 1, userRank: 1 },
    { teamid: 'entry-b', socialId: 'social-b', teamNo: 2, userRank: 2 },
    { teamid: 'entry-c', socialId: 'social-c', teamNo: 3, userRank: 4 },
  ],
  serviceMemberRows: [
    { socialId: 'self-social', user_guid: 'self', userTeamNo: [1] },
    { socialId: 'social-a', user_guid: 'guid-a', userTeamNo: [1] },
    { socialId: 'social-b', user_guid: 'guid-b', userTeamNo: [2] },
    { socialId: 'social-c', user_guid: 'guid-c', userTeamNo: [3] },
  ],
  // Exact allowed requests: the mock cannot succeed for the wrong manager,
  // team number, phase or GP. Each manager has different roster contents.
  rosterResponses: {
    '/services/user/gameplay/self/getteam/1/1/2/1': roster([101, 102, 103, 104, 105, 201, 202]),
    '/services/user/gameplay/self/getteam/1/1/1/9': roster([101, 102, 103, 104, 106, 201, 203]),
    '/services/user/opponentteam/opponentgamedayplayerteamget/1/guid-a/1/1/9': roster([102, 103, 104, 105, 107, 202, 203]),
    '/services/user/opponentteam/opponentgamedayplayerteamget/1/guid-b/2/1/9': roster([103, 104, 105, 106, 108, 203, 204]),
    '/services/user/opponentteam/opponentgamedayplayerteamget/1/guid-c/3/1/9': roster([104, 105, 106, 107, 109, 204, 205]),
    '/services/user/opponentteam/opponentgamedayplayerteamget/1/guid-a/1/2/11': roster([]),
    '/services/user/opponentteam/opponentgamedayplayerteamget/1/guid-b/2/2/11': roster([]),
    '/services/user/opponentteam/opponentgamedayplayerteamget/1/guid-c/3/2/11': roster([]),
  },
};
