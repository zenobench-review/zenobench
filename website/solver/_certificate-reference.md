## Certificate reference {#certificate-reference}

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

The two hub-duration vectors may differ. The header tests symmetry when `S` is listed and alignment when `T+AL` is listed. Structural bounds require `A1-NS` or `T+AL`. The work and price bounds use the hypotheses of the supplement's certificate appendix. Any division of integer weights by their gcd is also applied to the deadline by rounding down. A zero fastest makespan needs no lower-bound calculation. Otherwise the selected kind must rule out every plan below it, while each gap kind must establish the preceding point's cost.
