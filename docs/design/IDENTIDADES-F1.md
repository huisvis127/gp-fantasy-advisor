# Identidades visuales de F1

`lib/core/team_colors.dart` mantiene el registro único de los 11 constructores y los 22 pilotos del catálogo 2026. Un piloto obtiene siempre el color y el color de texto de su constructor. `visualIdentityFor` resuelve IDs, nombres y códigos conocidos mediante alias normalizados para que una misma identidad conserve el mismo resultado aunque la fuente cambie su forma de escribirla.

Los acentos son una paleta de interfaz inspirada en las libreas actuales. No representan valores oficiales de marca. Cada combinación `color`/`ink` mantiene contraste legible en la placa.

## Constructores

| ID | Nombre | Código | Acento | Texto | Alias principales |
|---|---|---:|---|---|---|
| `mercedes` | Mercedes | MER | `#27F4D2` | `#12161A` | Mercedes-AMG Petronas Formula One Team |
| `red_bull` | Red Bull Racing | RBR | `#3671C6` | `#FFFFFF` | Red Bull, Oracle Red Bull Racing |
| `ferrari` | Ferrari | FER | `#E8002D` | `#FFFFFF` | Scuderia Ferrari, Scuderia Ferrari HP |
| `mclaren` | McLaren | MCL | `#FF8000` | `#12161A` | McLaren Racing, McLaren Mastercard Formula 1 Team |
| `aston_martin` | Aston Martin | AMR | `#229971` | `#12161A` | Aston Martin F1 Team, Aston Martin Aramco |
| `alpine` | Alpine | ALP | `#0093CC` | `#12161A` | Alpine F1 Team, BWT Alpine F1 Team |
| `williams` | Williams | WIL | `#64C4FF` | `#12161A` | Williams Racing, Atlassian Williams Racing |
| `racing_bulls` | Racing Bulls | RB | `#6692FF` | `#12161A` | `rb`, RB F1 Team, Visa Cash App Racing Bulls, AlphaTauri, Toro Rosso |
| `audi` | Audi | AUD | `#A50F2D` | `#FFFFFF` | Audi F1 Team, Kick Sauber, Stake F1 Team Kick Sauber, Sauber |
| `haas` | Haas | HAA | `#B6BABD` | `#12161A` | Haas F1 Team, MoneyGram Haas F1 Team |
| `cadillac` | Cadillac | CAD | `#B6A36A` | `#171717` | Cadillac F1 Team, TWG Cadillac F1 Team |

## Pilotos 2026

Los dorsales siguientes son números de competición de la temporada, no posiciones del campeonato.

| ID | Piloto | Dorsal | Constructor |
|---|---|---:|---|
| `antonelli` | Kimi Antonelli | 12 | Mercedes |
| `russell` | George Russell | 63 | Mercedes |
| `hamilton` | Lewis Hamilton | 44 | Ferrari |
| `norris` | Lando Norris | 1 | McLaren |
| `leclerc` | Charles Leclerc | 16 | Ferrari |
| `piastri` | Oscar Piastri | 81 | McLaren |
| `max_verstappen` | Max Verstappen | 3 | Red Bull Racing |
| `hadjar` | Isack Hadjar | 6 | Red Bull Racing |
| `gasly` | Pierre Gasly | 10 | Alpine |
| `lawson` | Liam Lawson | 30 | Racing Bulls |
| `bearman` | Oliver Bearman | 87 | Haas |
| `colapinto` | Franco Colapinto | 43 | Alpine |
| `arvid_lindblad` | Arvid Lindblad | 41 | Racing Bulls |
| `sainz` | Carlos Sainz | 55 | Williams |
| `albon` | Alex Albon | 23 | Williams |
| `ocon` | Esteban Ocon | 31 | Haas |
| `bortoleto` | Gabriel Bortoleto | 5 | Audi |
| `alonso` | Fernando Alonso | 14 | Aston Martin |
| `hulkenberg` | Nico Hülkenberg | 27 | Audi |
| `bottas` | Valtteri Bottas | 77 | Cadillac |
| `perez` | Sergio Pérez | 11 | Cadillac |
| `stroll` | Lance Stroll | 18 | Aston Martin |

## Fuentes y reglas de resolución

- La [lista oficial F1 de números confirmados para 2026](https://www.formula1.com/en/latest/article/all-the-2026-f1-driver-numbers-confirmed-in-full.5rh7o9mPntG7NerzVk9onc) respalda los 22 dorsales, incluido el dorsal 1 de Lando Norris y el dorsal 3 de Max Verstappen.
- La [lista oficial de equipos F1 2026](https://www.formula1.com/en/teams) respalda los nombres de equipos y la alineación usada por el catálogo.
- El [reglamento deportivo FIA 2026, sección A](https://www.fia.com/system/files/documents/fia_2026_f1_regulations_-_section_a_general_provisions_-_iss_02_-_2026-02-27.pdf) permite que el campeón vigente use el dorsal 1; no obliga a usarlo. Por eso no se toma el campo API `permanentNumber` como dorsal mostrado de la temporada.
- `assets/driver_standings_2026.json` se usa para verificar que los IDs y constructores del registro cubren el roster local. Su campo `position` es el orden del campeonato y no alimenta el dorsal.

Si una identidad no se reconoce, se conserva el nombre facilitado o se presenta el ID de forma legible. Se usa un acento neutro. El dorsal queda nulo y `RacingIdentityBadge` muestra `—` con la etiqueta accesible «dorsal no verificado». Un número recibido por parámetro solo se usa cuando el registro no contiene uno. Las identidades de constructor no tienen dorsal.
