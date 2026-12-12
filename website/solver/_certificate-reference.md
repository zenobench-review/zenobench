## Certificate reference {#certificate-reference}

The supplement explains how the bounds certify the released fronts. This reference describes the certificate formats and bound kinds, proves the state limit for the balanced dynamic program, and covers the optional split bound. Acceptance concerns the mathematical transport model, subject to the stated assumptions and correct matching of certificate data to the instance.

### Reading the additional bound {#reading-the-additional-bound}

The notation and hypotheses are those of the supplement's certificate appendix. Here $q\ge1$ is an integer scaling factor, $\mu(a,b)\ge0$ is a flight price, and $\rho$ is a lower bound on the total price of a passenger route. A walk bound $V(M,x)$ is a checked lower bound on the weight of every plane walk reaching $x$ by deadline $M$. The bound $v\le V(M,{C_G})$ and $\rho({C_G})$ therefore apply to every complete plane and passenger route. The table $D^L$ agrees with listed central durations and uses validated lower durations for the other central flights. The assumptions (S), (H), (T) and (A1-NS) are those of the supplement.

### Retaining Central-Flight Durations {#retaining-central-flight-durations}

The supplement's "Bounds on Makespan and Cost" subsection shows that a plan can follow the same routes on shorter flights and wait for the time saved. A price bound checked on those flights therefore applies to the intended instance. The hub inequalities give the lower central table $$D^{\min}_{ij}=\max\{|d_i-d_j|,|{\bar d}_i-{\bar d}_j|\}\le D_{ij}.$$ The ordinary price certificate uses this table.

Longer central flights may support a stronger bound. A certificate can retain selected durations, listing pairs $i<j$ with one value for both directions. It uses $$D^L_{ij}=
 \begin{cases}
 0,&i=j,\\
 \text{listed duration},&\{i,j\}\text{ is listed},\\
 D^{\min}_{ij},&\text{otherwise}.
 \end{cases}$$ When the intended instance agrees with the listed entries, $D^L\le D$. The same waiting argument transfers the price bound from $D^L$ to that instance. This covers all its feasible plans, including flights absent from the witness plans. The supplement's "Verification and Instance Matching" subsection describes the separate audit that checks this agreement with the intended instance.

### Case Splits on Landing Counts {#case-splits-on-landing-counts}

The checker also accepts a `split` gap certificate. It divides plans by their integer numbers of landings and proves a price bound in each case. The selected benchmark certificates do not need this extension.

For a plan $P$, let $L_i(P)$ count its landings at city $i$, summed over all planes. Choose an integer charge $\lambda_i$ for each city and use flight weights $$w_\lambda(a,b)=q\,c(b)-\mu(a,b)+\lambda_b,$$ with $c(b)=\lambda_b=0$ at hubs. A *box* $B$ specifies a lower count $l_i\ge0$ and, optionally, an upper count $u_i$ for each city. It contains the plans with $l_i\le L_i(P)$ and $L_i(P)\le u_i$ wherever the upper count is present.

#### Proposition 1 (Price bound within a box) {#proposition-1-price-bound-within-a-box}

Let $q\ge1$, let $V$ be a walk bound for $w_\lambda$ up to $M$, and let $\rho$ be a route bound for $\mu$. For an integer $v\le V(M,{C_G})$, every feasible plan of cost $C$ and makespan at most $M$ satisfies $$p\,v+t\,\rho({C_G})\le qC+\sum_i\lambda_i L_i(P).$$ Suppose $u_i$ is present whenever $\lambda_i>0$. Put $k_i=u_i$ for $\lambda_i>0$ and $k_i=l_i$ otherwise. Every such plan in $B$ then satisfies []{#boxed-price-bound} $$C\ge\left\lceil\frac{p\,v+t\,\rho({C_G})-\sum_i\lambda_i k_i}{q}\right\rceil.
\tag{1}$$ Both inequalities remain valid when the bounds use a central table no longer than the intended table, with the same hub durations.

#### Proof {#proof}

The walk and passenger-route arguments used for the price bound give $p\,v\le qC-\Pi+\sum_i\lambda_i L_i(P)$ and $\Pi\ge t\rho({C_G})$. These prove the first inequality. Within the box, $\lambda_i L_i(P)\le\lambda_i k_i$ for every city, using its upper count for positive charges and its lower count for negative charges. Substitution and division by $q$ prove ([1](#boxed-price-bound)). Shortening central flights preserves the walk-bound argument by inserting waiting, as before.

A split certificate is a binary tree. A branch names a city $i$ and a nonnegative integer $k$. Its children cover $L_i(P)\le k$ and $L_i(P)\ge k+1$, intersected with the current box. A leaf supplies its own denominator, charges and flight prices. The checker constructs and validates its walk and route bounds on $D^L$, then uses ([1](#boxed-price-bound)), clipped below at zero. An infinite terminal walk bound rules out plans in that leaf. A failed inequality check, zero denominator, or missing upper count for a positive charge gives the leaf the bound zero. The bound of a branch is the smaller of its children's bounds. The root box has all lower counts zero and no upper counts.

#### Soundness of the split bound {#soundness-of-the-split-bound}

At a leaf, the proposition bounds every plan in its box. At a branch, every integer landing count satisfies one of its two alternatives. The plan belongs to the corresponding child box, so its cost is at least that child's bound and hence at least their minimum. Induction on the tree proves the root bound for every plan within the deadline. These are counts over all planes. Restricting each plane's walk separately by the same box would not establish this argument.

The `split` kind applies to gaps, not to the fastest-point field. It requires `T` or `T+AL` and the deadline one below the next listed makespan. Together with the other certificate obligations, the root bound proves completeness for every central table satisfying the assumptions and agreeing with the listed entries. The formal results are `Feasible.price_bound_landings_of_mem`, `treeBound_le`, and `CentralCert.checkSplit_sound_listed`.

### Certificate Formats and Bound Kinds {#certificate-formats-and-bound-kinds}

The released suite contains 90 certificates in format 1 and 132 in format 2. These counts are generated from the released certificate files. Table [1](#certificate-kinds) summarizes the supported checks, including the `search` and `split` kinds that the released certificates do not use. The assumptions refer to the mathematical instance, not just the entries present in the certificate.

  Format   Bound kind                                    What is checked                               Sufficient instance conditions
  -------- --------------------------------------------- --------------------------------------------- -----------------------------------------------------------------------
  1        `relaxed`                                     Symmetric relaxation $L_d$                    Symmetry, no central-table restriction.
  1        `forest`                                      Exact symmetric cost $E$                      Symmetry and (H). The format also requires its legacy `A1` token.
  2        `relaxed`                                     Relaxation with weights $2\min(d,{\bar d})$   No central-table restriction for this bound.
  2        `roles`, `lagrangian`, `balanced`, `search`   Role or scheduled-configuration cost bound    (A1-NS), or (T) and alignment.
  2        `odd`                                         One-plane cost table                          One plane and (H), or the separate (A1-NS) soundness result.
  2        `closed`, `work`                              Fastest-makespan lower bound                  Symmetry for `closed`. The `work` field requires `T` or `T+AL`.
  2        `price`, `price-central`                      Validated walk and route inequalities         `T` or `T+AL`, with agreement on listed central durations.
  2        `split`                                       Price bound in every landing-count case       `T` or `T+AL`, with agreement on listed central durations. Gaps only.

[]{#certificate-kinds}

#### Format 1 {#format-1}

The header checks $n\ge1$, $1\le p\le t$, symmetry and the token `S`. The fastest makespan must equal $2d_{\min}\lceil s/p\rceil$. Let $g$ be the gcd of the durations, set to one if all are zero. For a gap before $M_{i+1}$, the checker evaluates $L_d$ or $E$ after dividing durations by $g$, at level $$T_i=\left\lfloor\frac{M_{i+1}-1}{2g}\right\rfloor.$$ The value must be at least $C_i$. The relaxation lemma supplies this lower bound for `relaxed` gaps. Under (H), structural domination supplies it for `forest` gaps. Witness simulation and the minimum-cost check establish the other obligations, proving the front.

#### Format 2 {#format-2}

The two hub-duration vectors may differ. The header tests symmetry when `S` is listed and alignment when `T+AL` is listed. Structural bounds require `A1-NS` or `T+AL`. The work and price bounds use the hypotheses described above. Any division of integer weights by their gcd is also applied to the deadline by rounding down. A zero fastest makespan needs no lower-bound calculation. Otherwise the selected kind must rule out every plan below it, while each gap kind must establish the preceding point's cost.

#### State limit for the balanced dynamic program {#state-limit-for-the-balanced-dynamic-program}

The `balanced` check processes one plane at a time. At each city it records the number of drop-offs minus pick-ups on the planes processed so far. Take a balanced configuration whose plane loads meet the deadline. On each plane, pair as many drop-offs and pick-ups at the same city as possible. Replace each pair by two crossings there. This preserves cost, load, landing count and the odd parity of the plane's crossing count. Let $N$ be the number of remaining drop-offs. There are also $N$ pick-ups and at least one crossing per plane, so $2N+p\le s=2t-p$ and $N\le t-p$.

After any number of planes, let $\Delta$ be their imbalance vector and let $a$ count their drop-offs and pick-ups together. Each of those $a$ landings changes one coordinate by one, so $\|\Delta\|_1\le a$. The remaining $2N-a$ drop-offs and pick-ups have imbalance $-\Delta$, giving $\|\Delta\|_1\le 2N-a$ as well. Thus $\|\Delta\|_1\le\min(a,2N-a)\le N\le t-p$. Every prefix of the configuration therefore survives this state limit. Starting at zero cost, the program can take each plane's roles in turn and keep the least cost at each state. Its value at $s$ landings and zero imbalance is at most the configuration's cost. Under the domination conditions in Table [1](#certificate-kinds), this also bounds the cost of every plan meeting the deadline.

#### The one-plane check {#the-one-plane-check}

The suite includes 15 certificates with `fastest odd`. This branch requires $p=1$ and the token `H`. Put $w_i=d_i+{\bar d}_i$ and let $g$ be their gcd, again using one if all vanish. Below makespan $M$, its bound is $$G_{w/g}\!\left[s,\left\lfloor\frac{M-1}{g}\right\rfloor\right].$$ Under (H), every one-plane plan yields $s=2t-1$ of its landings whose total $w$-weight is no greater than its makespan. Thus the table bounds its cost. An infinite value below the first point proves that point fastest, and the finite gap bounds establish completeness. The same reasoning applies under (A1-NS). The formal statement is `Cert2.checkOdd_sound`, with the separate (A1-NS) statement `Cert2.checkOdd_sound_A1NS`.

#### Input-matching audit {#input-matching-audit}

A separate audit matches the recorded sizes, durations, costs and front to the intended instance and tests each certificate's recorded duration conditions on its full central table. The artifacts include the per-instance verdicts and tests that reject deliberately altered inputs.

This audit remains outside the checker soundness proof.

### Search Bound {#search-bound}

The released certificates do not use this bound. It relies on the scheduled-configuration characterization under the instance conditions in Table [1](#certificate-kinds). The `search` check enumerates the scheduled configurations of cost below a proposed bound, including all visit orders and matches at the same city. It retains configurations with each role load at most the deadline. Any configuration meeting the deadline satisfies that filter. If enumeration finishes without such a schedule, no omitted configuration could meet both limits. Exhaustion is required for this conclusion. A search stopped by a resource limit supplies no such lower bound.

### Work Bound for Other Plane Endpoints {#work-bound-for-other-plane-endpoints}

The following extension accompanies the work-bound proof. Under the hub triangles, the potential used in that proof satisfies $0\le\psi(i)\le\Phi$. If planes may end anywhere, this gives $R_k-B_k\le\Phi$, so the same work bound follows from $R_k+B_k\le M$.

### The Work Bound for General Potentials {#the-work-bound-for-general-potentials}

Let $\psi$ assign a nonnegative integer to each location, with $\psi({C_I})=0$ and $\psi({C_G})=\Phi$. Suppose that every flight $a\to b$ of duration $\delta(a,b)$ satisfies $$|\psi(b)-\psi(a)|\le\delta(a,b).$$ For a flight, write its rise as $\max(\psi(b)-\psi(a),0)$ and its fall as $\max(\psi(a)-\psi(b),0)$. Their sum is at most the flight duration.

#### Proposition 2 (Work bound) {#proposition-2-work-bound}

For every such potential and every feasible plan of makespan $M$, $$t\Phi\le p\left\lfloor\frac{M+\Phi}{2}\right\rfloor .$$ Consequently, for $1\le p\le t$, $$M\ge\left\lceil\frac{(2t-p)\Phi}{p}\right\rceil .$$ Under (H), or under its counterpart for the goal hub, one can take $\Phi=\min_i(d_i+{\bar d}_i)$.

![](../images/general-work-potential.svg)

[]{#general-fig-supp-work-potential}

Potential along a plane route. Rises sum to $R_k$, falls to $B_k$, and their difference is $\Phi$. Horizontal spacing does not represent flight duration.

#### Proof {#proof-1}

Every passenger must make net progress $\Phi$. We compare the resulting total progress with what the planes can achieve by time $M$.

#### 1. Count the progress carried by the planes {#count-the-progress-carried-by-the-planes}

A passenger's flights form a route from ${C_I}$ to ${C_G}$, even when the passenger changes planes. The sum of rises on that route is at least $\Phi$. A flight carries at most one passenger, so summing over passengers gives $$t\Phi\le\sum_{k=1}^p R_k,$$ where $R_k$ is the total rise of plane $k$'s flights. Empty flights may add more rise, which preserves this inequality.

#### 2. Bound the progress of one plane {#bound-the-progress-of-one-plane}

Let $B_k$ be that plane's total fall, as in Figure [1](#general-fig-supp-work-potential). It starts at potential 0 and ends at potential $\Phi$. Also, its flights do not overlap and rise plus fall is at most flight duration. Hence $$R_k-B_k=\Phi,
 \qquad
 R_k+B_k\le M.$$ Adding these relations gives $2R_k\le M+\Phi$. Since $R_k$ is an integer, $$R_k\le\left\lfloor\frac{M+\Phi}{2}\right\rfloor .$$

#### 3. Sum the plane bounds {#sum-the-plane-bounds}

The first two steps yield $$t\Phi\le\sum_k R_k
 \le p\left\lfloor\frac{M+\Phi}{2}\right\rfloor .$$ Dropping the floor and rearranging gives $(2t-p)\Phi\le pM$. Rounding the resulting lower bound on the integer makespan proves the second assertion.

#### 4. Choose a potential from the hub durations {#choose-a-potential-from-the-hub-durations}

Under (H), take $\Phi=\min_i(d_i+{\bar d}_i)$ and $$\psi(i)=\min(d_i,\Phi).$$ For an initial-hub flight, the potential change is at most $d_i$. For a goal-hub flight, $\Phi-\psi(i)\le{\bar d}_i$ follows from $\Phi\le d_i+{\bar d}_i$. For a central flight, truncating at $\Phi$ cannot increase a difference, so $$|\psi(i)-\psi(j)|\le|d_i-d_j|\le D_{ij}.$$ Thus this potential meets every required inequality. Under the goal-hub counterpart of (H), the same argument uses $\psi(i)=\Phi-\min({\bar d}_i,\Phi)$.
