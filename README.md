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

- Target network: **Gno.land Onyx testnet** (chain-id `onyx-1`,
  RPC `https://rpc.onyx.testnets.gno.land:443`).
- Deployment link: _added after testnet deployment (build stage 2)._

## License

MIT
