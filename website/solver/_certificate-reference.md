## Certificate specification {#specification}

[]{#what-a-certificate-proves}[]{#what-a-certificate-proves-1}

For $r\ge1$ points $(C_i,M_i)$ in order of strictly increasing makespan and strictly decreasing
cost, the checker verifies one plan per point, the fastest makespan $M_1$ and the minimum
cost $C_r=(2t-p)\min_i c_i$. Gap $i$ requires a lower bound of at least $C_i$ on every plan
finishing by $M_{i+1}-1$. A one-point front has no gaps.

The table gives sufficient conditions for each check. The full certificate must meet the
[conditions](../instances/model.qmd#assumptions) for all its checks. ZenoBench uses neither
`search` nor `split`, but both are supported.

::: {#certificate-kinds}
| Format | Bound | What the checker needs |
|---|---|---|
| 1 | `relaxed` | Symmetry alone |
| 1 | `forest` | Symmetry and H, with the file token `A1` |
| 2 | `relaxed` | No condition on central flight times |
| 2 | `roles`, `lagrangian`, `balanced`, `search` | A1-NS or T with alignment |
| 2 | `closed` | Symmetry, fastest time only |
| 2 | `work` | T, fastest time only |
| 2 | `odd` | One plane and H |
| 2 | `price`, `price-central` | T, with matching durations for listed flights |
| 2 | `split` | T, with matching durations for listed flights, gaps only |
:::

### File layout {#syntax}

[]{#syntax-1}[]{#plan-semantics-obligation-1}[]{#plan-semantics-obligation-1-1}[]{#example-1}

::: {.callout-note collapse="true" appearance="simple"}
## Lines, indices and plan checks

The following is a template. Brackets mark optional blocks. Repeat each row or group
the indicated number of times. The `fastest` line is mandatory in format 2 and absent
in format 1. Only format 2 permits a `central` block.

```text
zeno-certificate <format>
instance <n> <t> <p>
d <n durations from the start hub>
dbar <n durations from the goal hub>
c <n landing costs>
[central <k>
 <i> <j> <duration>                 repeated k times]
assume <zero or more tokens>
front <r>
<cost> <makespan>                  repeated r times
[fastest <bound and data>]
plan <point index> <p>             one group per point
plane <plane index> <m>            one group per plane
<from> <to> <depart> <arrive> <passenger>   m legs
lower-bounds <r minus 1>
<gap index> <bound and data>       one line per gap
end
```

Use space-separated tokens and decimal integers. Only Lagrangian multipliers and split
charges can have a minus sign. The readers ignore blank lines and lines starting with `#`.
The C++ reader limits magnitudes to $2^{36}$, each of $n,t,p$ to $10^5$ and the total number
of legs to $10^7$. The header requires $n\ge1$ and $1\le p\le t$. List points, planes
within a plan and gaps in order starting at 1.

- **Locations.** The start hub is 0, central cities are $1,\ldots,n$ and the goal hub
  is $n+1$. A leg between a hub and a central city uses the corresponding `d` or `dbar`
  duration. A direct flight between hubs is forbidden.
- **Central flights.** The optional block has $k\ge1$ distinct pairs $1\le i<j\le n$.
  Each entry gives the time in both directions and must respect the listed assumptions.
  A plan can fly between two central cities only on a listed pair, with the specified duration.
- **Planes.** Each route starts at the start hub at time 0 or later and ends at the goal hub.
  Each leg departs from the previous arrival location, at or after that arrival.
- **Passengers.** A leg carries one passenger numbered from 1 to $t$, or 0 for an empty flight.
  Each passenger's legs must form a route from the start hub to the goal hub, with enough time
  for every connection. Boarding and leaving a plane take no time.
- **Objectives.** Sum the landing costs at central cities, including empty flights.
  The makespan is the last plane arrival. Both values must match the listed point.

No further data may follow `end`. The [Lean parser]({{< meta zs-repo >}}lean/ZenoFront/Checker/Parse.lean)
and [C++ reader]({{< meta zs-repo >}}src/zeno/certificate.cpp) implement this syntax.
:::

### Format 1 {#format-1}

::: {.callout-note collapse="true" appearance="simple"}
## Symmetric durations

The header must list `S` and have $d_i=\bar d_i$ for every city. With $s=2t-p$,
the first makespan must be $2\min_i d_i\lceil s/p\rceil$.

Let $g$ be the gcd of the durations, or 1 if all are zero. Divide the durations by $g$.
For gap $i$, use the level
$$T_i=\left\lfloor \frac{M_{i+1}-1}{2g}\right\rfloor.$$

- `relaxed` minimises cost over $p$ nonempty groups with $s$ landings in total and
  duration sum at most $T_i$ per group. The groups need not support a transfer forest.
- `forest` imposes the transfer constraints as well. The checker computes the exact
  symmetric cost at this level. For [soundness](../proofs.qmd#node-theorem-8-2),
  H suffices. The solver writes `A1` for this check when A1 or AΔ holds.
  Both imply H. The C++ checker also accepts the spelling `A1|AD`, but the Lean checker
  requires `A1` for a `forest` gap.

If every gap uses `relaxed`, the proof applies to every central table.
:::

### Format 2 {#format-2}

[]{#format-2-non-symmetric-instances}[]{#format-2-non-symmetric-instances-1}[]{#version-2-non-symmetric-instances}[]{#version-2-non-symmetric-instances-1}

::: {.callout-note collapse="true" appearance="simple"}
## Fastest time and gap bounds

The two duration vectors may differ. The checker compares them for equality when `S`
is listed and checks for crossed pairs when `T+AL` is listed. The latter token requires
alignment and also states T. Only a check using the full instance can test the inequalities
on unlisted central flights.

A bound below time $M$ uses deadline $M-1$. When a table divides integer weights by their
gcd $g$, it uses level $\lfloor(M-1)/g\rfloor$, taking $g=1$ if all weights vanish.

**Fastest time.** Nothing can finish before $M_1=0$. Otherwise `closed` checks the
symmetric formula and `work` requires `T` or `T+AL` and the equality
$$M_1=\left\lceil\frac{(2t-p)\min_i(d_i+\bar d_i)}{p}\right\rceil.$$
The kinds `relaxed`, `roles`, `balanced` and `search` can also prove that no plan fits
below $M_1$. Prices and one-plane certificates have separate checks below.

**Gaps.** The `relaxed` calculation uses groups as in format 1, now with weight
$2\min(d_i,\bar d_i)$ per landing. It needs no central-flight assumption.
The next four bounds require `A1-NS` or `T+AL`. Each plane makes an odd number of
crossings. A crossing through city $i$ takes $d_i+\bar d_i$, a drop-off $2d_i$
and a pick-up $2\bar d_i$.

- [`roles`](../proofs.qmd#node-proposition-8-3) takes the larger of two lower bounds.
  First enforce the crossing counts and give other landings their relaxed weight.
  Then bound the total crossing weight of all $s=2t-p$ landings by $p(M-1)$.
- [`lagrangian`](../proofs.qmd#node-proposition-8-4) takes $n$ signed integers
  $\mu_i$ after the keyword. Add $\mu_i$ to the cost of a drop-off at $i$ and subtract
  it from the cost of a pick-up there. These changes cancel in a balanced plan.
  Minimise the resulting cost without enforcing that balance. This kind is for gaps only.
- [`balanced`](../proofs.qmd#node-proposition-8-5) enforces equal numbers of drop-offs
  and pick-ups at each city. The checker must finish its cost calculation.
- [`search`](../proofs.qmd#node-proposition-8-6) also accounts for waiting.
  Check every relevant order and matching of visits. No cheaper schedule may meet the deadline.

The [structural proof](../proofs.qmd#node-theorem-8-7) and the
[aligned case](../proofs.qmd#node-theorem-8-8) explain when these calculations
exclude improvements by any feasible plan.
:::

[]{#one-plane-certificates-the-kind-odd-and-the-assumption-h}[]{#one-plane-certificates-the-kind-odd-and-the-assumption-h-1}

::: {.callout-note collapse="true" appearance="simple"}
## One plane

A one-plane certificate lists `H`, has no `central` block and uses `fastest odd` and
`odd` for every gap. No passenger can change planes. At a deadline $M-1$, minimise
the cost of $2t-1$ landings with total weight at most $M-1$, using weight $d_i+\bar d_i$
at city $i$. For the fastest point no such choice may fit. For a gap the minimum cost
must reach the required bound.

The [one-plane theorem](../proofs.qmd#node-theorem-8-11) also gives soundness under
A1-NS. The file still needs the token `H`. Use `odd` throughout for compatibility with
both readers. The C++ checker permits some mixed cases that the Lean checker rejects.
:::

### Flight prices {#price}

::: {.callout-note collapse="true" appearance="simple"}
## How to verify a price bound

After `price` or `price-central`, write `M q k` and $k$ triples `from to price` on
the same line. Here $M$ is the deadline, $q\ge1$ the denominator and $\mu(a,b)$ the
nonnegative numerator on a directed flight. Unlisted prices are zero. Reject duplicate
flights, unknown locations and any pair of hubs. The pricing calculation includes
zero-duration loops at central cities.

Both bounds require `T` or `T+AL`.

- `price` uses the shortest durations permitted by T for **all** pairs of central cities,
  $d'_{ij}=\max(|d_i-d_j|,|\bar d_i-\bar d_j|)$.
- `price-central` uses the recorded durations for listed pairs and $d'_{ij}$ for the
  others. It requires a `central` block. [This bound](../proofs.qmd#node-theorem-8-13)
  can be stronger when listed flights take longer.

For gap $i$, require $M=M_{i+1}-1$. Give each flight weight
$w(a,b)=q\,c(b)-\mu(a,b)$, with $c(b)=0$ at hubs.
A plane's weight includes empty flights. A passenger accumulates prices along the whole
route, even when changing planes. Each flight carries at most one passenger.

Let $V(\tau,x)$ bound the weight of a plane route reaching $x$ by $\tau$ from below.
Let $\rho(x)$ bound the price of a passenger route to $x$ from below.
Start with $V(0,C_I)\le0$ and $\rho(C_I)\le0$. Check the following inequalities
for every flight of duration $\delta$ whenever the times are within $0,\ldots,M$.

$$
\begin{aligned}
V(\tau+1,x)&\le V(\tau,x),\\
V(\tau+\delta,b)&\le V(\tau,a)+w(a,b),\\
\rho(b)&\le \rho(a)+\mu(a,b).
\end{aligned}
$$

The checker computes $V$ in time order, allowing waiting and positive-duration flights
before relaxing zero-duration flights at each time. It uses $n+2$ Bellman–Ford rounds
for these flights and for the route prices. A failed inequality rejects the bound.

Write $v=V(M,C_G)$ and $u=\rho(C_G)$. An infinite $v$ excludes every plan by the deadline.
Otherwise the [price bound](../proofs.qmd#node-proposition-3-8) must give
$$\left\lceil (p\,v+t\,u)/q\right\rceil\ge C_i.$$
In the crossed example $v=-34$ and $u=37$. The two planes and three passengers give
$\lceil(2(-34)+3(37))/3\rceil=15$.

For `fastest price` or `fastest price-central` with $M_1>0$, require $M=M_1-1$
and use $w(a,b)=-\mu(a,b)$. An infinite $v$ or $p\,v+t\,u>0$ rules out an earlier finish.
:::

### Case splits {#split}

::: {.callout-note collapse="true" appearance="simple"}
## How to verify a split bound

A gap line `i split M tree` requires `T` or `T+AL` and $M=M_{i+1}-1$.
A plane can land in a city only an integer number of times. If the price bound is too low,
a separate price bound for each possible range of landing counts may suffice.

- `branch x k left right` puts plans with at most $k$ landings at city $x$ in the left
  subtree and plans with at least $k+1$ in the right. Each split covers both cases.
- `leaf q m` is followed by $m$ pairs `city charge`, then `k` and $k$ price triples
  as above. Each city may have one signed charge. Other cities and the hubs have charge zero.

Write the whole tree on one line in this order. Reject invalid city indices, duplicate
charges, incomplete trees and trailing values. The option `--splits FILE` takes one
`M tree` per line. The solver checks supplied trees without searching for them.

At each leaf, use the ranges of landing counts imposed by the branches, starting from
$[0,\infty)$ for every city. Use listed flight durations when available and the least
durations allowed by T otherwise. Add the charge $h_b$ at the destination to each weight
$q\,c(b)-\mu(a,b)$ and recheck the price inequalities.

For a positive $h_x$, let $k_x$ be the upper end of the range at $x$, which must be finite.
For a negative $h_x$, use the lower end. The correction bounds the total added charge from
above. The [leaf bound](../proofs.qmd#node-proposition-8-14) is
$$\left\lceil\frac{p\,v+t\,u-\sum_x h_x k_x}{q}\right\rceil.$$
The checker verifies a bound in every leaf and takes the smallest.
It must be at least $C_i$ [for the gap to close](../proofs.qmd#node-theorem-8-15).
:::
