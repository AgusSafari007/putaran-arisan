# Putaran — Rotating Savings Circles (Arisan On-Chain)

Putaran is a Gno.land realm that runs **arisan** — rotating savings and credit
associations (ROSCA) — entirely on-chain.

An arisan is how millions of Indonesians save together: every member
contributes a fixed amount each round, and the whole pot goes to one member
per round until everyone has received it exactly once. In the real world a
treasurer holds the cash, records are kept by hand, and nothing stops a member
from disappearing right after an early payout. Putaran removes the treasurer:
contributions are real coins sent with each call, the realm pays the pot out
automatically the moment a round completes, and the full history stays
publicly readable on-chain.

Built for the **Gnome Tavern Hackathon | Gno.land** (DoraHacks).

## How it works

1. **Create a circle** — `CreateCircle(name, contribution, maxMembers)`:
   name, contribution per round (in `ugnot`), and 3–12 seats. The creator is
   automatically the first member; payout order = join order.
2. **Join** — `JoinCircle(id)`: anyone can take an open seat. When the last
   seat is taken, the circle becomes active and round 1 begins.
3. **Contribute** — `Contribute(id)`: each member calls it once per round,
   sending exactly the contribution amount with the call. The realm verifies
   the coins actually sent — a promise is not enough.
4. **The pot rotates** — the moment the last member contributes, the realm
   pays the full pot (`contribution × members`) to that round's recipient,
   records the payout, and opens the next round. No treasurer, no middleman.
5. **Completion** — after every member has received the pot exactly once, the
   circle is marked completed. Members, contributions per round, and the
   payout history remain permanently readable via `Render`.

## Public pages (Render)

- `Render("")` — list of all circles with status, seats, and contribution.
- `Render("<id>")` — one circle: members in payout order, who already
  contributed this round, and the full payout history.

## Functions

| Function | Type | Description |
| --- | --- | --- |
| `CreateCircle(name string, contribution int64, maxMembers int64) uint64` | crossing | Open a new circle; caller becomes member #1 |
| `JoinCircle(id uint64)` | crossing | Take an open seat |
| `Contribute(id uint64)` | crossing | Send this round's contribution; triggers the payout when the round completes |
| `CircleCount() int` | query | Number of circles |
| `Render(path string) string` | render | Public markdown pages |

All mutating functions accept user calls only (`maketx call`), verify the
caller, and verify the exact coins sent before touching state.

## Run the tests locally

Requires the Gno toolchain (`gno`) from
[github.com/gnolang/gno](https://github.com/gnolang/gno):

```sh
cd putaran
gno test . -v
```

The suite covers circle creation and validation, joining rules, exact-amount
contribution checks, double-contribution and non-member rejection, a full
three-round rotation with balance checks, and Render output.

## Deployment

- Network: **Gno.land Onyx testnet** (chain-id `onyx-1`,
  RPC `https://rpc.onyx.testnets.gno.land:443`).
- Package path: `gno.land/r/g1aqhhynum35ng7uusx6sermp7ajug2jh5tx8j3c/putaran`
- **Live realm (gnoweb):**
  https://onyx.testnets.gno.land/r/g1aqhhynum35ng7uusx6sermp7ajug2jh5tx8j3c/putaran
- Deploy transaction (`addpkg`):
  `Hy7uhvRRN/M3jDWrv0DgCHInmjWSxgp+6pmy56VIp4s=` (block height 1525216)

## Live demo — one full circle, end-to-end on Onyx

On 30 Nov 2026 a complete circle ran on the live realm with three project
test accounts. Circle **"Arisan Demo" (id 1)**: contribution
1 GNOT (1000000ugnot) per member per round, 3 members, 3 rounds — finished
with status **completed**, every member received the 3 GNOT pot exactly once.

- Circle page (members, status, full payout history, rendered by the realm
  itself): https://onyx.testnets.gno.land/r/g1aqhhynum35ng7uusx6sermp7ajug2jh5tx8j3c/putaran:1
- Members, in payout order:
  1. `g1aqhhynum35ng7uusx6sermp7ajug2jh5tx8j3c` (creator) — pot in round 1
  2. `g1g4v4z7dgxxa63vn6ll7u724m0y50y0ehrpmart` — pot in round 2
  3. `g1ntttsrdzsa2tafs9p8ffz84u54clc0yygvjlfp` — pot in round 3

Transaction hashes (Onyx):

| Step | Tx hash |
| --- | --- |
| Deploy realm (`addpkg`) | `Hy7uhvRRN/M3jDWrv0DgCHInmjWSxgp+6pmy56VIp4s=` |
| CreateCircle → id 1 | `ZBpXg8RbC5TGmcYKj3U55F6XdggV89zJe9BYlEdTldw=` |
| JoinCircle (member 2) | `+/S0VuhzREW3JDSawpYbbqmXPulAO4vsk8HMM2yVMfc=` |
| JoinCircle (member 3) | `uvQqtqpr+Tdo5OOMe454SK+7bhIE7rCWpp2A5HYNPng=` |
| Contribute round 1 (×3) | `nBNxGf0L+IQB2xLpGSi5QboTCxYZrpdfAl/+ml85RBw=`, `kSOnTqBVcgcujoVS7PA1EmL+FAhDD7AMJeAuqkPZBH4=`, `ud3RmzFXX8ErCvtHhrNBp2VUO/zCOI2xGriq0evJkgc=` |
| Contribute round 2 (×3) | `4Mm4MSBpO3UBCYOSy1P5QqnuwTg5ARBZSDd0kNyNJzg=`, `eBIsJ3Yontg7TCJyzXEHHyoeNcyx6/EL+gzGsVLXnPs=`, `+rkFB0JW0GJ3XQmBpO21PIxfhbIwozwrrXZLS6vJPv4=` |
| Contribute round 3 (×3) | `/U4GM6KNpUYF4Can5BoJBurZNkxBbY4kl80IIsEycLE=`, `EC7abFs3k6EXxwI4UNxjxAygXGVFtTof/THmhbI7ms4=`, `tSDtJ8JUwNY7kFbBJ9u+MQ00DqmrSVhQo9HSBSwsEMo=` |

The payout history in the circle page above is written by the realm itself
at the moment each round completes — it is the on-chain record of the demo.

## License

MIT
