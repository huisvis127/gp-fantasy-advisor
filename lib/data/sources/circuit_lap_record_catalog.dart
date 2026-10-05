import '../../domain/models/circuit_lap_record.dart';

/// Verified against Formula 1's own circuit guides and Grand Prix pages on
/// 5 October 2026. F1 defines these as race lap records, excluding qualifying.
/// An absent circuit ID intentionally means that no official, layout-matched
/// record was verified for the circuit layout used by that Grand Prix.
class CircuitLapRecordCatalog {
  CircuitLapRecordCatalog._();

  static const checkedOn = '2026-10-05';

  static const Map<String, CircuitLapRecord> records = {
    'albert_park': CircuitLapRecord(
      time: '1:19.813',
      driver: 'Charles Leclerc',
      year: 2024,
      sourceUrl:
          'https://www.formula1.com/en/latest/article/circuit-guide-2026-australian-grand-prix-albert-park.19zPlhKhMbTaVNFIPKAAMa',
      checkedOn: checkedOn,
    ),
    'shanghai': CircuitLapRecord(
      time: '1:32.238',
      driver: 'Michael Schumacher',
      year: 2004,
      sourceUrl:
          'https://www.formula1.com/en/latest/article/circuit-guide-everything-you-need-to-know-about-the-shanghai-international.1b0f0ghbsPMRsHJoHTt6eB',
      checkedOn: checkedOn,
    ),
    'suzuka': CircuitLapRecord(
      time: '1:30.965',
      driver: 'Kimi Antonelli',
      year: 2025,
      sourceUrl:
          'https://www.formula1.com/en/latest/article/circuit-guide-everything-you-need-to-know-about-the-suzuka-circuit.2BbgsRdkeux78UBGbmYiZV',
      checkedOn: checkedOn,
    ),
    'bahrain': CircuitLapRecord(
      time: '1:31.447',
      driver: 'Pedro de la Rosa',
      year: 2005,
      sourceUrl:
          'https://www.formula1.com/en/information/bahrain-international-circuit.2CaIdaOTCgQ3Yfnb37NmSS',
      checkedOn: checkedOn,
    ),
    'sepang': CircuitLapRecord(
      time: '1:34.080',
      driver: 'Sebastian Vettel',
      year: 2017,
      sourceUrl: 'https://www.formula1.com/en/racing/2026/bahrain',
      checkedOn: checkedOn,
    ),
    'jeddah': CircuitLapRecord(
      time: '1:30.734',
      driver: 'Lewis Hamilton',
      year: 2021,
      sourceUrl:
          'https://www.formula1.com/en/latest/article/need-to-know-the-most-important-facts-stats-and-trivia-ahead-of-the-2025-saudi-arabian-grand-prix.6A0OrkHOtZDMRyFg16hMbY',
      checkedOn: checkedOn,
    ),
    'miami': CircuitLapRecord(
      time: '1:29.708',
      driver: 'Max Verstappen',
      year: 2023,
      sourceUrl:
          'https://www.formula1.com/en/latest/article/circuit-guide-everything-you-need-to-know-about-the-miami-international-autodrome.zMEQ1nU4xZKuvc9EsGXDr',
      checkedOn: checkedOn,
    ),
    'imola': CircuitLapRecord(
      time: '1:15.484',
      driver: 'Lewis Hamilton',
      year: 2020,
      sourceUrl:
          'https://www.formula1.com/en/latest/article/need-to-know-the-most-important-facts-stats-and-trivia-ahead-of-the-2025-emilia-romagna-grand-prix.7tIS2Cfdc8PVE1gUCVqJHI',
      checkedOn: checkedOn,
    ),
    'monaco': CircuitLapRecord(
      time: '1:12.909',
      driver: 'Lewis Hamilton',
      year: 2021,
      sourceUrl:
          'https://www.formula1.com/en/latest/article/circuit-guide-everything-you-need-to-know-about-the-circuit-de-monaco.vFsmfGHr6RWyLFtxi58wi',
      checkedOn: checkedOn,
    ),
    'catalunya': CircuitLapRecord(
      time: '1:15.743',
      driver: 'Oscar Piastri',
      year: 2025,
      sourceUrl:
          'https://www.formula1.com/en/latest/article/circuit-guide-everything-you-need-to-know-about-the-circuit-de-barcelona-catalunya.7i1UoRE8Za0Jk4LI0r68qk',
      checkedOn: checkedOn,
    ),
    'villeneuve': CircuitLapRecord(
      time: '1:13.078',
      driver: 'Valtteri Bottas',
      year: 2019,
      sourceUrl:
          'https://www.formula1.com/en/latest/article/circuit-guide-everything-you-need-to-know-about-the-circuit-gilles-villeneuve.5RUqO9YE80jmCiuODWNX9g',
      checkedOn: checkedOn,
    ),
    'red_bull_ring': CircuitLapRecord(
      time: '1:07.924',
      driver: 'Oscar Piastri',
      year: 2025,
      sourceUrl:
          'https://www.formula1.com/en/latest/article/circuit-guide-everything-you-need-to-know-about-the-red-bull-ring.76j6twpa7Be26Prj6fO90F',
      checkedOn: checkedOn,
    ),
    'silverstone': CircuitLapRecord(
      time: '1:27.097',
      driver: 'Max Verstappen',
      year: 2020,
      sourceUrl:
          'https://www.formula1.com/en/latest/article/circuit-guide-everything-you-need-to-know-about-silverstone-2026.5Sl0O8g393enBWVIkjRzOr',
      checkedOn: checkedOn,
    ),
    'spa': CircuitLapRecord(
      time: '1:44.701',
      driver: 'Sergio Perez',
      year: 2024,
      sourceUrl:
          'https://www.formula1.com/en/latest/article/circuit-guide-everything-you-need-to-know-about-the-circuit-de-spa-francorchamps.pC5N3J3W9LEj8REFvU6FX',
      checkedOn: checkedOn,
    ),
    'hungaroring': CircuitLapRecord(
      time: '1:16.627',
      driver: 'Lewis Hamilton',
      year: 2020,
      sourceUrl:
          'https://www.formula1.com/en/latest/article/circuit-guide-everything-you-need-to-know-about-the-hungaroring.4ddtLbzLWLRjli7Y793jqh',
      checkedOn: checkedOn,
    ),
    'zandvoort': CircuitLapRecord(
      time: '1:11.097',
      driver: 'Lewis Hamilton',
      year: 2021,
      sourceUrl:
          'https://www.formula1.com/en/latest/article/circuit-guide-everything-you-need-to-know-about-circuit-zandvoort.3yxmn4LiWkbNTKpad7IRSo',
      checkedOn: checkedOn,
    ),
    'monza': CircuitLapRecord(
      time: '1:20.901',
      driver: 'Lando Norris',
      year: 2025,
      sourceUrl:
          'https://www.formula1.com/en/latest/article/circuit-guide-everything-you-need-to-know-about-the-autodromo-nazionale-monza.51PKqBRlxNs0fzLWQzsnd0',
      checkedOn: checkedOn,
    ),
    'baku': CircuitLapRecord(
      time: '1:43.009',
      driver: 'Charles Leclerc',
      year: 2019,
      sourceUrl:
          'https://www.formula1.com/en/latest/article/need-to-know-the-most-important-facts-stats-and-trivia-ahead-of-the-2026-azerbaijan-grand-prix.3PkKCxoeboOkSc18pCB2z',
      checkedOn: checkedOn,
    ),
    'madring': CircuitLapRecord(
      time: '1:35.587',
      driver: 'George Russell',
      year: 2026,
      sourceUrl: 'https://www.formula1.com/en/racing/2026/spain',
      checkedOn: checkedOn,
    ),
    'marina_bay': CircuitLapRecord(
      time: '1:33.808',
      driver: 'Lewis Hamilton',
      year: 2025,
      sourceUrl:
          'https://www.formula1.com/en/latest/article/what-makes-the-singapore-grand-prix-special-and-why-you-should-see-it.f9it2DEDEjL9ZEjvQIMRq',
      checkedOn: checkedOn,
      layoutNote: 'Configuración vigente desde 2023.',
    ),
    'americas': CircuitLapRecord(
      time: '1:36.169',
      driver: 'Charles Leclerc',
      year: 2019,
      sourceUrl:
          'https://www.formula1.com/en/latest/article/need-to-know-the-most-important-facts-stats-and-trivia-ahead-of-the-2025-united-states-grand-prix.1jmVcZ1nggWJpoUO6OLkjA',
      checkedOn: checkedOn,
    ),
    'rodriguez': CircuitLapRecord(
      time: '1:17.774',
      driver: 'Valtteri Bottas',
      year: 2021,
      sourceUrl:
          'https://www.formula1.com/en/latest/article/need-to-know-the-most-important-facts-stats-and-trivia-ahead-of-the-2025-mexico-city-grand-prix.25jpn16FhpRZvIpC4ULU5w',
      checkedOn: checkedOn,
    ),
    'interlagos': CircuitLapRecord(
      time: '1:10.540',
      driver: 'Valtteri Bottas',
      year: 2018,
      sourceUrl:
          'https://www.formula1.com/en/latest/article/need-to-know-the-most-important-facts-stats-and-trivia-ahead-of-the-2025-sao.4q3WPe5DWYcZPJ3ThYZole',
      checkedOn: checkedOn,
    ),
    'vegas': CircuitLapRecord(
      time: '1:34.876',
      driver: 'Lando Norris',
      year: 2024,
      sourceUrl:
          'https://www.formula1.com/en/latest/article/need-to-know-the-most-important-facts-stats-and-trivia-ahead-of-the-2025-las.2I0688JAOAFKCPbDIZGPZo',
      checkedOn: checkedOn,
    ),
    'losail': CircuitLapRecord(
      time: '1:22.384',
      driver: 'Lando Norris',
      year: 2024,
      sourceUrl:
          'https://www.formula1.com/en/latest/article/need-to-know-the-most-important-facts-stats-and-trivia-ahead-of-the-2025-qatar-grand-prix.6DxCdCUowmWJJQMOTOPZI7',
      checkedOn: checkedOn,
    ),
    'yas_marina': CircuitLapRecord(
      time: '1:25.637',
      driver: 'Kevin Magnussen',
      year: 2024,
      sourceUrl:
          'https://www.formula1.com/en/latest/article/need-to-know-the-most-important-facts-stats-and-trivia-ahead-of-the-2025-abu.5pGXiI5uO3um15txovxKwc',
      checkedOn: checkedOn,
    ),
  };
}
