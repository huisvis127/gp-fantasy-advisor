import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gp_fantasy_advisor/data/db/database.dart';

void main() {
  test('v2 upgrade keeps personal team and bank; adds agenda and F1 allowance', () async {
    final executor = NativeDatabase.memory(
      setup: (connection) {
        connection.execute(
          'CREATE TABLE races (season INTEGER NOT NULL, round INTEGER NOT NULL, '
          'race_name TEXT NOT NULL, circuit_id TEXT NOT NULL, circuit_name TEXT NOT NULL, '
          'country TEXT NOT NULL, date INTEGER NOT NULL, has_sprint INTEGER NOT NULL DEFAULT 0, '
          'PRIMARY KEY(season,round))',
        );
        connection.execute(
          'CREATE TABLE my_team_table (id INTEGER PRIMARY KEY, '
          'driver_ids_csv TEXT NOT NULL, constructor_ids_csv TEXT NOT NULL, '
          'remaining_budget_millions REAL NOT NULL, boosted_driver_id TEXT, '
          'source TEXT NOT NULL, chips_used_csv TEXT NOT NULL DEFAULT \'\')',
        );
        connection.execute(
          "INSERT INTO my_team_table VALUES (0,'a,b,c,d,e','f,g',3.2,'a','manual','Wildcard')",
        );
        connection.execute(
          "INSERT INTO races VALUES (2026,1,'Test GP','circuit','Circuit','Country',0,0)",
        );
        connection.execute('PRAGMA user_version = 2');
      },
    );
    final database = AppDatabase.forTesting(executor);
    addTearDown(database.close);
    final saved = await database.loadMyTeam();
    expect(saved!.driverIdsCsv, 'a,b,c,d,e');
    expect(saved.remainingBudgetMillions, 3.2);
    expect(saved.chipsUsedCsv, 'Wildcard');
    expect(saved.freeTransfersAvailable, 2);
    expect((await database.allRaces(2026)).single.sessionScheduleJson, '[]');
  });
}
