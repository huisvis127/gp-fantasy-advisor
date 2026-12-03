import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/domain/models/league_analytics.dart';
import 'package:gp_fantasy_advisor/domain/models/league_team_details.dart';

void main() {
  test('official points match teamId even when an owner GUID comes first', () {
    final snapshot = <String, dynamic>{
      'gameDay': 19,
      'leagueHistory': {
        'league': {
          '19': {
            'memRank': [
              {
                'yUserGuid': 'owner-a',
                'teamId': 'entry-a',
                'teamNo': 1,
                'gdPoints': 0,
              },
              {
                'yUserGuid': 'owner-a',
                'teamId': 'entry-b',
                'teamNo': 2,
                'gdPoints': -7,
              },
              {
                'yUserGuid': 'owner-b',
                'teamId': 'entry-c',
                'userTeamNo': [3],
                'gdPoints': 42,
              },
            ],
          },
        },
      },
    };
    for (final entry in {
      'entry-a:1': 0,
      'entry-b:2': -7,
      'entry-c:3': 42,
    }.entries) {
      final details = LeagueTeamDetails.fromSnapshot(
        snapshot,
        'league',
        LeagueMemberTrend(key: entry.key, name: entry.key),
        [],
      );
      expect(details.weekendPoints, entry.value, reason: entry.key);
      expect(details.available, isFalse);
    }
  });

  LeagueMemberTrend member(String key, {bool current = false}) =>
      LeagueMemberTrend(key: key, name: 'Equipo $key')..isCurrentUser = current;

  test(
    'official nested id objects select one team and preserve captain and GP',
    () {
      final detail = {
        'gameDay': 4,
        'Data': {
          'Value': {
            'userTeam': [
              {
                'teamno': 1,
                'playerid': [
                  for (var id = 101; id <= 107; id++) {'id': id},
                ],
              },
              {
                'teamno': 2,
                'capplayerid': 20,
                'playerid': [
                  for (final id in [20, 21, 22, 23, 24, 30, 31])
                    {'id': id, 'playerpostion': id},
                ],
              },
            ],
          },
        },
      };
      final snapshot = <String, dynamic>{
        'gameDay': 5,
        'leagueTeamDetails': {
          'league': {'entry:2': detail},
        },
      };
      final assets = [
        for (var id = 20; id <= 24; id++)
          _asset(id, 'driver-$id', 'Driver $id', 4, id),
        _asset(30, 'c-30', 'Constructor 30', 4, 10, constructor: true),
        _asset(31, 'c-31', 'Constructor 31', 4, 11, constructor: true),
      ];
      final result = LeagueTeamDetails.fromSnapshot(
        snapshot,
        'league',
        member('entry:2'),
        assets,
      );
      expect(result.available, isTrue);
      expect(result.gameDayId, 4);
      expect(result.drivers.map((asset) => asset.playerId), [
        '20',
        '21',
        '22',
        '23',
        '24',
      ]);
      expect(result.constructors.map((asset) => asset.playerId), ['30', '31']);
      expect(result.drivers.first.boostMultiplier, 2);
    },
  );

  test('mapea el equipo por owner y teamno, con captain x2 una sola vez', () {
    final snapshot = <String, dynamic>{
      'gameDay': 5,
      'guid': 'me',
      'teams': {
        'Data': {
          'Value': [
            {'teamno': 1, 'teamname': 'Mi equipo 1'},
            {'teamno': 2, 'teamname': 'Mi equipo 2'},
          ],
        },
      },
      'teamDetails': {
        '1': _rosterDetail([10, 11, 12, 13, 14, 15, 16]),
        '2': _rosterDetail([20, 21, 22, 23, 24, 30, 31], captainId: 20),
      },
    };
    final assets = [
      _asset(10, 'wrong', 'Piloto equivocado', 5, 999),
      _asset(20, 'max_verstappen', 'Max Verstappen', 5, 0),
      _asset(21, 'lando_norris', 'Lando Norris', 5, -4),
      _asset(22, 'perez', 'Sergio Perez', 5, 3),
      _asset(23, 'russell', 'George Russell', 5, 5),
      _asset(24, 'alonso', 'Fernando Alonso', 5, 7),
      _asset(30, 'mclaren', 'McLaren', 5, 12, constructor: true),
      _asset(31, 'ferrari', 'Ferrari', 5, 13, constructor: true),
    ];

    final details = LeagueTeamDetails.fromSnapshot(
      snapshot,
      'league',
      member('me:2', current: true),
      assets,
    );

    expect(details.available, isTrue);
    expect(details.teamNumber, 2);
    expect(details.gameDayId, 5);
    expect(details.teamName, 'Mi equipo 2');
    expect(details.drivers.map((asset) => asset.playerId), [
      '20',
      '21',
      '22',
      '23',
      '24',
    ]);
    expect(details.constructors.map((asset) => asset.assetId), [
      'mclaren',
      'ferrari',
    ]);
    expect(details.drivers.first.points, 0);
    expect(details.drivers.first.boostMultiplier, 2);
    expect(details.drivers.first.boostedPoints, 0);
    expect(details.drivers[1].points, -4);
    expect(details.drivers[1].boostMultiplier, 1);
    expect(details.weekendPoints, 36);
  });

  test('NoNegative usa puntos oficiales y dobla al capitán una sola vez', () {
    final snapshot = <String, dynamic>{
      'gameDay': 5,
      'leagueTeamDetails': {
        'league': {
          'gasly-team:1': {
            'gameDay': 5,
            'boosterid': 5,
            'Data': {
              'Value': {
                'capPlayerId': 20,
                'userTeam': [
                  {
                    'playerid': [20, 21, 22, 23, 24],
                  },
                  {
                    'playerid': [30, 31],
                  },
                ],
              },
            },
          },
        },
      },
    };
    final assets = [
      _asset(
        20,
        'gasly',
        'Pierre Gasly',
        5,
        0,
        noNegativePoints: 7,
        sessions: [
          {'sessiontype': 'Qualifying', 'points': -2, 'nonegative_points': 3},
          {'sessiontype': 'Race', 'points': 2, 'nonegative_points': 4},
        ],
      ),
      _asset(21, 'driver-21', 'Driver 21', 4, -3, noNegativePoints: 17),
      _asset(22, 'driver-22', 'Driver 22', 5, 2, noNegativePoints: 2),
      _asset(23, 'driver-23', 'Driver 23', 5, 3, noNegativePoints: 3),
      _asset(24, 'driver-24', 'Driver 24', 5, 4, noNegativePoints: 4),
      _asset(30, 'constructor-30', 'Constructor 30', 5, 5, constructor: true),
      _asset(
        31,
        'constructor-31',
        'Constructor 31',
        5,
        -2,
        constructor: true,
        noNegativePoints: 6,
      ),
    ];

    final details = LeagueTeamDetails.fromSnapshot(
      snapshot,
      'league',
      member('gasly-team:1'),
      assets,
    );
    final gasly = details.drivers.firstWhere((asset) => asset.playerId == '20');
    final missingNoNegative = details.drivers.firstWhere(
      (asset) => asset.playerId == '21',
    );

    expect(details.available, isTrue);
    expect(gasly.points, 7);
    expect(gasly.boostMultiplier, 2);
    expect(gasly.boostedPoints, 14);
    expect(gasly.sessions.map((session) => session.points), [3, 4]);
    expect(missingNoNegative.points, isNull);
    expect(details.constructors.last.points, 6);

    final inactiveDetail = <String, dynamic>{
      'gameDay': 5,
      'boosterInventory': [
        {'boosterid': 5},
      ],
      'Data': {
        'Value': {
          'capPlayerId': 20,
          'userTeam': [
            {
              'playerid': [20, 21, 22, 23, 24],
            },
            {
              'playerid': [30, 31],
            },
          ],
        },
      },
    };
    final inactiveBoost = LeagueTeamDetails.fromSnapshot(
      {
        ...snapshot,
        'leagueTeamDetails': {
          'league': {'gasly-team:1': inactiveDetail},
        },
      },
      'league',
      member('gasly-team:1'),
      assets,
    );
    expect(
      inactiveBoost.drivers
          .firstWhere((asset) => asset.playerId == '20')
          .points,
      0,
    );
  });

  test('Final Fix con swaps deja puntos por activo pendientes', () {
    final snapshot = <String, dynamic>{
      'gameDay': 5,
      'leagueTeamDetails': {
        'league': {
          'rival:1': {
            'gameDay': 5,
            'boosterid': 3,
            'playerSwapDetails': [
              {'swapped_out_player': 20, 'race_category': 'Q'},
            ],
            'Data': {
              'Value': {
                'userTeam': [
                  {
                    'playerid': [20, 21, 22, 23, 24],
                  },
                  {
                    'playerid': [30, 31],
                  },
                ],
              },
            },
          },
        },
      },
      'leagueHistory': {
        'league': {
          '5': {
            'leaderboard': [
              {'userGuid': 'rival', 'teamNo': 1, 'gdPoints': 123},
            ],
          },
        },
      },
    };
    final assets = [
      _asset(20, 'driver-20', 'Driver 20', 5, 8),
      _asset(21, 'driver-21', 'Driver 21', 5, 4),
      _asset(22, 'driver-22', 'Driver 22', 5, 3),
      _asset(23, 'driver-23', 'Driver 23', 5, 2),
      _asset(24, 'driver-24', 'Driver 24', 5, 1),
      _asset(30, 'constructor-30', 'Constructor 30', 5, 5, constructor: true),
      _asset(31, 'constructor-31', 'Constructor 31', 5, 6, constructor: true),
    ];

    final details = LeagueTeamDetails.fromSnapshot(
      snapshot,
      'league',
      member('rival:1'),
      assets,
    );

    expect(details.available, isTrue);
    expect(details.weekendPoints, 123);
    expect(details.drivers.every((asset) => asset.points == null), isTrue);
    expect(details.constructors.map((asset) => asset.points), [5, 6]);
  });

  test(
    'un rival sin captura queda sin alineación y no hereda el equipo propio',
    () {
      final snapshot = <String, dynamic>{
        'gameDay': 3,
        'teams': {
          'Value': [
            {'teamno': 1, 'yuserGuid': 'me', 'teamname': 'Mi equipo'},
          ],
        },
        'teamDetails': {
          '1': {
            'Data': {
              'Value': {
                'userTeam': [
                  {
                    'playerid': [10],
                  },
                ],
              },
            },
          },
        },
      };
      final details = LeagueTeamDetails.fromSnapshot(
        snapshot,
        'league',
        member('opponent'),
        [_asset(10, 'verstappen', 'Max Verstappen', 3, 20)],
      );

      expect(details.available, isFalse);
      expect(details.assets, isEmpty);
      expect(details.weekendPoints, isNull);
    },
  );

  test('usa el guid global y el nombre para elegir entre equipos propios', () {
    final snapshot = <String, dynamic>{
      'guid': 'me',
      'gameDay': 2,
      'teams': {
        'Value': [
          {'teamno': 1, 'teamname': 'Neon Keys Racing'},
          {'teamno': 2, 'teamname': 'Neon Keys Racing 2'},
        ],
      },
      'teamDetails': {
        '1': _rosterDetail([11, 12, 13, 14, 15, 16, 17]),
        '2': _rosterDetail([22, 23, 24, 25, 26, 27, 28]),
      },
    };

    final details = LeagueTeamDetails.fromSnapshot(
      snapshot,
      'league',
      LeagueMemberTrend(key: 'me', name: 'Neon Keys Racing 2')
        ..isCurrentUser = true,
      [
        _asset(11, 'wrong', 'Otro piloto', 2, 70),
        _asset(22, 'leclerc', 'Charles Leclerc', 2, 12),
        _asset(23, 'sainz', 'Carlos Sainz', 2, 8),
        _asset(24, 'hamilton', 'Lewis Hamilton', 2, 7),
        _asset(25, 'norris', 'Lando Norris', 2, 6),
        _asset(26, 'verstappen', 'Max Verstappen', 2, 10),
        _asset(27, 'mercedes', 'Mercedes', 2, 5, constructor: true),
        _asset(28, 'ferrari', 'Ferrari', 2, 4, constructor: true),
      ],
    );

    expect(details.available, isTrue);
    expect(details.teamNumber, 2);
    expect(details.drivers.first.playerId, '22');
    expect(details.drivers, hasLength(5));
    expect(details.constructors, hasLength(2));
  });

  test(
    'usa roster rival guardado por liga y puntos explícitos del event board',
    () {
      final snapshot = <String, dynamic>{
        'gameDay': 4,
        'leagueTeamDetails': {
          'league': {
            'rival:2': {
              'gameDay': 4,
              ..._rosterDetail([44, 45, 46, 47, 48, 49, 50]),
            },
          },
        },
        'leagueHistory': {
          'league': {
            '4': {
              'Data': {
                'Value': {
                  'leaderboard': [
                    {'userGuid': 'rival', 'teamNo': 2, 'cur_points': 0},
                  ],
                },
              },
            },
          },
        },
      };
      final details = LeagueTeamDetails.fromSnapshot(
        snapshot,
        'league',
        member('rival:2'),
        [
          _asset(44, 'alonso', 'Fernando Alonso', 4, 99),
          _asset(45, 'sainz', 'Carlos Sainz', 4, 7),
          _asset(46, 'hamilton', 'Lewis Hamilton', 4, 8),
          _asset(47, 'norris', 'Lando Norris', 4, 9),
          _asset(48, 'verstappen', 'Max Verstappen', 4, 10),
          _asset(49, 'mclaren', 'McLaren', 4, 11, constructor: true),
          _asset(50, 'ferrari', 'Ferrari', 4, 12, constructor: true),
        ],
      );

      expect(details.available, isTrue);
      expect(details.userGuid, 'rival');
      expect(details.teamNumber, 2);
      expect(
        details.drivers.firstWhere((asset) => asset.playerId == '44').points,
        99,
      );
      // Un cero explícito del event board prevalece sobre la suma del roster.
      expect(details.weekendPoints, 0);
    },
  );

  test('mega captain x3 respeta total cero de la fila yuserGuid', () {
    final snapshot = <String, dynamic>{
      'gameDay': 4,
      'leagueTeamDetails': {
        'league': {
          'rival': {
            'gameDay': 4,
            ..._rosterDetail([88, 89, 90, 91, 92, 93, 94], megaCaptainId: 88),
          },
        },
      },
      'leagueHistory': {
        'league': {
          '4': {
            'Data': {
              'Value': {
                'leaderboard': [
                  {'yuserGuid': 'rival', 'gdpoints': 0},
                ],
              },
            },
          },
        },
      },
    };
    final details =
        LeagueTeamDetails.fromSnapshot(snapshot, 'league', member('rival'), [
          _asset(88, 'hamilton', 'Lewis Hamilton', 4, 10),
          _asset(89, 'norris', 'Lando Norris', 4, 5),
          _asset(90, 'verstappen', 'Max Verstappen', 4, 7),
          _asset(91, 'leclerc', 'Charles Leclerc', 4, 8),
          _asset(92, 'sainz', 'Carlos Sainz', 4, 9),
          _asset(93, 'mercedes', 'Mercedes', 4, 10, constructor: true),
          _asset(94, 'ferrari', 'Ferrari', 4, 11, constructor: true),
        ]);

    final megaCaptain = details.drivers.firstWhere(
      (asset) => asset.playerId == '88',
    );
    expect(megaCaptain.boostMultiplier, 3);
    expect(megaCaptain.boostedPoints, 30);
    expect(details.drivers, hasLength(5));
    expect(details.constructors, hasLength(2));
    expect(details.weekendPoints, 0);
  });

  test('mantiene puntos desconocidos null y no usa total de temporada', () {
    final snapshot = <String, dynamic>{
      'gameDay': 6,
      'teams': {
        'Value': [
          {'teamno': 1, 'yuserGuid': 'me', 'teamname': 'Mi equipo'},
        ],
      },
      'teamDetails': {
        '1': {
          'Data': {
            'Value': {
              'userTeam': [
                {
                  'playerid': [60, 61],
                },
              ],
            },
          },
        },
      },
      'leaderboards': {
        'league': {
          'Value': {
            'leaderboard': [
              {'userGuid': 'me', 'cur_points': 1234, 'ovpoints': 1234},
            ],
          },
        },
      },
    };
    final details = LeagueTeamDetails.fromSnapshot(
      snapshot,
      'league',
      member('me'),
      [
        _asset(60, 'perez', 'Sergio Perez', 6, 8),
        _asset(61, 'russell', 'George Russell', 5, 90),
      ],
    );

    expect(details.drivers.first.points, 8);
    expect(details.drivers.last.points, isNull);
    expect(details.weekendPoints, isNull);
  });

  test('una captura de GP anterior solo usa puntos de ese mismo GP', () {
    final snapshot = <String, dynamic>{
      'gameDay': 8,
      'leagueTeamDetails': {
        'league': {
          'rival': {
            'gameDay': 7,
            'Data': {
              'Value': {
                'userTeam': [
                  {
                    'playerid': [77],
                  },
                ],
              },
            },
          },
        },
      },
    };
    final details = LeagueTeamDetails.fromSnapshot(
      snapshot,
      'league',
      member('rival'),
      [_asset(77, 'sainz', 'Carlos Sainz', 8, 99)],
    );

    expect(details.gameDayId, 7);
    expect(details.available, isFalse);
    expect(details.drivers.single.points, isNull);
    expect(details.drivers, hasLength(1));
    expect(details.weekendPoints, isNull);
  });

  test('no usa puntos ambiguos entre filas con el mismo yuserGuid', () {
    final snapshot = <String, dynamic>{
      'gameDay': 9,
      'leagueTeamDetails': {
        'league': {
          'same-owner': {
            'gameDay': 9,
            'Data': {
              'Value': {
                'userTeam': [
                  {
                    'playerid': [99],
                  },
                ],
              },
            },
          },
        },
      },
      'leagueHistory': {
        'league': {
          '9': {
            'Data': {
              'Value': {
                'leaderboard': [
                  {
                    'yuserGuid': 'same-owner',
                    'team_name': 'Neon A',
                    'gdpoints': 120,
                  },
                  {
                    'yuserGuid': 'same-owner',
                    'team_name': 'Neon B',
                    'gdpoints': 80,
                  },
                ],
              },
            },
          },
        },
      },
    };
    final details = LeagueTeamDetails.fromSnapshot(
      snapshot,
      'league',
      member('same-owner'),
      [_asset(99, 'alonso', 'Fernando Alonso', 8, 15)],
    );

    expect(details.available, isFalse);
    expect(details.drivers, hasLength(1));
    expect(details.weekendPoints, isNull);
  });

  test('resuelve teamid a socialId solo con una fila oficial inequívoca', () {
    final snapshot = <String, dynamic>{
      'gameDay': 4,
      'leaderboards': {
        'league': {
          'memRank': [
            {
              'teamid': 'team-7',
              'teamNo': 2,
              'userTeamNo': [1, 2],
              'socialId': 'social-7',
              'teamName': 'Equipo siete',
            },
          ],
        },
      },
      'leagueTeamDetails': {
        'league': {
          'social-7:2': {
            'gameDay': 4,
            'Data': {
              'Value': {
                'userTeam': [
                  {
                    'playerid': [1, 2, 3, 4, 5],
                  },
                  {
                    'playerid': [6, 7],
                  },
                ],
              },
            },
          },
        },
      },
    };
    final assets = [
      for (var id = 1; id <= 5; id++)
        _asset(id, 'driver-$id', 'Driver $id', 4, id),
      _asset(6, 'constructor-1', 'Constructor 1', 4, 4, constructor: true),
      _asset(7, 'constructor-2', 'Constructor 2', 4, 5, constructor: true),
    ];

    final details = LeagueTeamDetails.fromSnapshot(
      snapshot,
      'league',
      member('team-7:2'),
      assets,
    );

    expect(details.available, isTrue);
    expect(details.teamNumber, 2);
    expect(details.drivers, hasLength(5));
    expect(details.constructors, hasLength(2));
  });

  test(
    'mapa de activos vacío deja una alineación capturada como no disponible',
    () {
      final snapshot = <String, dynamic>{
        'gameDay': 4,
        'leagueTeamDetails': {
          'league': {
            'rival:1': {
              'gameDay': 4,
              'Data': {
                'Value': {
                  'userTeam': [
                    {
                      'playerid': [1, 2, 3, 4, 5],
                    },
                    {
                      'playerid': [6, 7],
                    },
                  ],
                },
              },
            },
          },
        },
      };

      final details = LeagueTeamDetails.fromSnapshot(
        snapshot,
        'league',
        member('rival:1'),
        const [],
      );

      expect(details.available, isFalse);
      expect(details.assets, isEmpty);
    },
  );

  test(
    'siete selecciones con un piloto duplicado no forman un roster válido',
    () {
      final snapshot = <String, dynamic>{
        'gameDay': 4,
        'leagueTeamDetails': {
          'league': {
            'rival:1': {
              'gameDay': 4,
              'Data': {
                'Value': {
                  'userTeam': [
                    {
                      'playerid': [1, 1, 2, 3, 4],
                    },
                    {
                      'playerid': [6, 7],
                    },
                  ],
                },
              },
            },
          },
        },
      };
      final assets = [
        for (var id = 1; id <= 4; id++)
          _asset(id, 'driver-$id', 'Driver $id', 4, id),
        _asset(6, 'constructor-1', 'Constructor 1', 4, 4, constructor: true),
        _asset(7, 'constructor-2', 'Constructor 2', 4, 5, constructor: true),
      ];

      final details = LeagueTeamDetails.fromSnapshot(
        snapshot,
        'league',
        member('rival:1'),
        assets,
      );

      expect(details.available, isFalse);
      expect(details.drivers, hasLength(4));
      expect(details.constructors, hasLength(2));
    },
  );
}

Map<String, dynamic> _asset(
  int id,
  String canonicalId,
  String name,
  int round,
  num points, {
  bool constructor = false,
  num? noNegativePoints,
  List<Map<String, dynamic>>? sessions,
}) => {
  'id': '$id',
  'PlayerId': id,
  'canonical_id': canonicalId,
  'display_name': name,
  'is_constructor': constructor,
  'round': round,
  'GamedayPoints': points,
  if (noNegativePoints != null) 'NoNegativePoints': noNegativePoints,
  if (sessions != null) 'SessionWisePoints': sessions,
};

Map<String, dynamic> _rosterDetail(
  List<int> playerIds, {
  int? captainId,
  int? megaCaptainId,
}) => {
  'Data': {
    'Value': {
      if (captainId != null) 'capPlayerId': captainId,
      if (megaCaptainId != null) 'mgCapPlayerId': megaCaptainId,
      'userTeam': [
        {'playerid': playerIds},
      ],
    },
  },
};
