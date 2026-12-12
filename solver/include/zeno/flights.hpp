#pragma once

#include <zeno/instance.hpp>
#include <zeno/plan.hpp>

#include <cstdint>
#include <memory>
#include <optional>
#include <string>
#include <vector>

namespace zeno
{
/// Cities x and y are crossed when d_x < d_y and dbar_y < dbar_x; the
/// durations are aligned when no pair is crossed.
struct Alignment
{
    bool aligned = true;
    std::int64_t crossedPairs = 0;
    /// One crossed pair (0-based), -1 when aligned.
    int x = -1, y = -1;
};

[[nodiscard]] Alignment checkAlignment(const std::vector<Time>& d, const std::vector<Time>& dbar);

struct FlightAssumptions
{
    /// (A1): d_ij >= d_i + d_j for every central flight. False for
    /// non-symmetric durations.
    bool a1 = false;
    /// (AΔ): dur(a, b) <= dur(a, x) + dur(x, b) over C_I, C_G and the central cities.
    bool triangle = false;
    /// (A1-NS): d_ij >= min(d_i + d_j, dbar_i + dbar_j) for every central flight.
    bool a1ns = false;
    /// (T): d_ij >= |d_i - d_j| and d_ij >= |dbar_i - dbar_j| for every central flight.
    bool hubTriangles = false;
    /// A central flight that violates (T) (0-based cities, i < j), -1 when (T) holds.
    int shortI = -1, shortJ = -1;
    Alignment alignment;

    [[nodiscard]] bool exactSymmetric() const noexcept { return a1 || triangle; }
    [[nodiscard]] bool alignedRoute() const noexcept { return hubTriangles && alignment.aligned; }
    /// Every feasible plan is weakly dominated by a scheduled configuration.
    [[nodiscard]] bool schedDominated() const noexcept { return a1ns || alignedRoute(); }
};

/// Exact integer arithmetic, O(n^3). The instance must be valid.
[[nodiscard]] FlightAssumptions checkFlights(const Instance& instance);

/// A potential is 0 at C_I, potential[i] at city i and phi at C_G, and changes
/// by at most the flight duration along every flight; then
/// p * M >= (2t - p) * phi for every plan of makespan M.
struct WorkBound
{
    /// Shortest route from C_I to C_G, central flights included.
    Time phi = 0;
    /// min_i (d_i + dbar_i). Equals phi under (T); certificates use this value
    /// since they hold no central flights.
    Time hubPhi = 0;
    /// ceil((2t - p) * phi / p).
    Time bound = 0;
    Time hubBound = 0;
    /// min(shortest route from C_I to i, phi).
    std::vector<Time> potential;
};

/// For 1 <= p <= t and phi >= 0.
[[nodiscard]] Time workBoundOf(Time phi, int t, int p);

/// Throws std::logic_error if the returned potential fails its own check.
[[nodiscard]] WorkBound workBound(const Instance& instance);

// Price bound. Prices mu(a, b) >= 0 and a denominator q >= 1 give a flight
// a -> b the weight q c(b) - mu(a, b). A walk bound V and a route bound rho
// then give every plan of makespan at most M the cost bound
// ceil((p V(M, C_G) + t rho(C_G)) / q). With weights -mu, a positive value or
// an infinite V(M, C_G) proves no plan has makespan at most M.
//
// Certificates hold no central table, so bounds are computed on the least
// table (T) allows, max(|d_i - d_j|, |dbar_i - dbar_j|), or on that table
// with the certificate's listed central flights substituted.

/// Locations: 0 = C_I, 1..n the central cities, n + 1 = C_G.
struct FlightPrice
{
    int from = 0;
    int to = 0;
    std::int64_t price = 0;
    auto operator<=>(const FlightPrice&) const = default;
};

/// A flight not listed has price 0.
struct PriceProof
{
    Time level = 0;
    std::int64_t q = 1;
    std::vector<FlightPrice> prices;
    auto operator<=>(const PriceProof&) const = default;
};

/// Every ordered pair of locations but hub pairs, plus a self-loop of
/// duration 0 on each city.
struct PriceFlight
{
    int from = 0;
    int to = 0;
    Time duration = 0;
};

/// Sorted by (from, to).
[[nodiscard]] std::vector<PriceFlight> triLowerFlights(const Instance& instance);

/// As triLowerFlights, but a pair named in `listed` (either order, first entry
/// wins) takes the listed duration. The instance's central table is not read.
[[nodiscard]] std::vector<PriceFlight> listedFlights(const Instance& instance, const std::vector<CentralEntry>& listed);

/// Every pair i < j with the instance's duration, sorted.
[[nodiscard]] std::vector<CentralEntry> centralTable(const Instance& instance);

struct PriceEvaluation
{
    bool verified = false;
    std::string error;
    bool reachable = false;  ///< V(M, C_G) is finite
    std::int64_t walk = 0;   ///< V(M, C_G), when reachable
    std::int64_t route = 0;  ///< rho(C_G)
    std::int64_t value = 0;  ///< p V(M, C_G) + t rho(C_G), when reachable
    /// With costs: max(0, ceil(value / q)), or kInfCost when V(M, C_G) is
    /// infinite. 0 when not verified.
    Cost bound = 0;
    /// Without costs: verified, and V(M, C_G) infinite or value > 0.
    bool infeasible = false;
};

/// Weights are q c(b) - mu(a, b) with `costs`, -mu(a, b) without. Zero-duration
/// flights are relaxed with n + 2 Bellman-Ford rounds per time layer. An
/// overflow makes the evaluation unverified. O(level * (n + 2)^2).
/// `charge`, one integer per city, is added to the weight of every landing in
/// that city; `value` and `bound` are then those of the charged weights.
[[nodiscard]] PriceEvaluation evaluatePrice(const Instance& instance, const PriceProof& proof, bool costs,
                                            const std::vector<CentralEntry>& listed = {}, const std::vector<std::int64_t>* charge = nullptr);

// Case splits on landing counts. The price bound holds for fractional plans,
// so it can stay below every integral plan's cost. A branch splits on
// "at most k landings in city x" versus "at least k + 1". A leaf bounds its
// box of landing counts with a charged price bound:
//   ceil((p V + t rho - sum_x ch(x) k(x)) / q),
// k(x) = hi(x) if ch(x) >= 0 and lo(x) otherwise. The tree bound is the least
// leaf bound.

/// Leaf: q, charges (0-based city, charge), prices. Branch: city (0-based), k,
/// and children (at most k landings, then at least k + 1).
struct SplitTree
{
    bool leaf = true;
    std::int64_t q = 1;
    std::vector<std::pair<int, std::int64_t>> charges;
    std::vector<FlightPrice> prices;
    int city = 0;
    std::int64_t k = 0;
    std::vector<SplitTree> children;
};

struct SplitProof
{
    Time level = 0;
    SplitTree tree;
};

struct SplitEvaluation
{
    bool verified = false;
    std::string error;
    Cost bound = 0;         ///< least leaf bound (kInfCost if none is finite); 0 when not verified
    int leaves = 0;
    int depth = 0;
};

/// A city with a positive charge needs an upper end in its box. An overflow
/// makes the evaluation unverified.
[[nodiscard]] SplitEvaluation evaluateSplit(const Instance& instance, const SplitProof& proof, const std::vector<CentralEntry>& listed = {});

struct PriceSearchOptions
{
    int iterations = 1000;
    /// Ascent budget in flight relaxations; a level that cannot fit
    /// `minIterations` is skipped. About 1.3-2 ns per unit, so ~0.2 s per search.
    std::uint64_t work = 100'000'000;
    int minIterations = 50;
    /// Budget for verified evaluations, in (level + 1) * flights units.
    std::uint64_t evaluationWork = 50'000'000;
    /// Levels above this are skipped so certificate checks stay cheap (about
    /// 0.3 s per use in the Lean checker).
    std::uint64_t verifyWork = 4'000'000;
    std::vector<std::int64_t> denominators{1, 2, 3, 4, 6, 8, 12};
    /// Run the LP first, and the ascent only if the LP gives no verdict.
    bool program = true;
    /// LP budget in PriceProgram::work units; no clock, so runs are reproducible.
    std::uint64_t programWork = 200'000'000;
    /// Largest denominator tried to make the LP's fractional prices integral.
    std::int64_t maxDenominator = 1000;
};

struct PriceProgram
{
    std::optional<PriceProof> proof;
    bool ran = false;                ///< false: beyond the size caps or the budget
    /// Optimum reached and below the target (up to floating point): stop
    /// searching. Not a statement about the instance.
    bool finished = false;
    /// Floating-point optimum when solved with a target. A search hint
    /// (ThreadTarget::costFloor), never a stated bound.
    std::optional<double> optimum;
    int pivots = 0;
    int evaluations = 0;
    /// Per pivot 2 * rows^2 plus the pricing DP's relaxations; rows^3 per
    /// basis factorisation.
    std::uint64_t work = 0;
};

/// Revised simplex in column form (walks and routes as columns, priced by DP);
/// the prices are the duals of the flight rows. Floating point only chooses
/// candidates: a proof is returned only if evaluatePrice verifies it exactly.
/// A proof with denominator <= 12 returns at once. Deterministic. The instance
/// must be valid.
[[nodiscard]] PriceProgram solvePriceProgram(const Instance& instance, Time level, std::optional<Cost> target,
                                             const PriceSearchOptions& options = {}, const std::vector<CentralEntry>& listed = {});

/// Warm-starts each program from the previous basis when that one had a target
/// and a level not above this one (lower-level walks stay feasible). Results
/// therefore depend on call order. The instance must outlive the object.
class PricePrograms
{
public:
    explicit PricePrograms(const Instance& instance, const PriceSearchOptions& options = {}, const std::vector<CentralEntry>& listed = {});
    ~PricePrograms();
    PricePrograms(PricePrograms&&) noexcept;
    PricePrograms& operator=(PricePrograms&&) noexcept;

    /// PriceSearchOptions::programWork is not read.
    [[nodiscard]] PriceProgram solve(Time level, std::optional<Cost> target, std::uint64_t work);

private:
    struct State;
    std::unique_ptr<State> state_;
};

struct PriceSearch
{
    std::optional<PriceProof> proof;
    bool skipped = false;            ///< beyond the size caps: nothing was tried
    int iterations = 0;
    int evaluations = 0;
    bool program = false;
    bool byProgram = false;
    bool programFinished = false;    ///< the ascent was not run
    std::optional<double> optimum;
    int pivots = 0;
};

/// LP first, then projected supergradient ascent with Polyak steps if the LP
/// gives no verdict. Prices of zero-duration flights stay at most q c(b) so no
/// zero-duration cycle has negative weight. The instance must be valid.
[[nodiscard]] PriceSearch searchPrices(const Instance& instance, Time level, std::optional<Cost> target,
                                       const PriceSearchOptions& options = {});
} // namespace zeno
