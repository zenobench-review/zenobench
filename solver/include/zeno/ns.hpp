#pragma once

#include <zeno/flights.hpp>
#include <zeno/instance.hpp>
#include <zeno/ns_search.hpp>
#include <zeno/plan.hpp>
#include <zeno/solve.hpp>

#include <cstdint>
#include <optional>
#include <string>
#include <vector>

namespace zeno
{
/// How a gap of the non-symmetric bracket is closed. Every kind but Relaxed
/// and Odd needs FlightAssumptions::schedDominated.
enum class GapProof : std::uint8_t
{
    Open,
    Relaxed,   ///< relaxation with role weight min(2 d, 2 dbar): no assumption on central flights
    Roles,     ///< role relaxation: each plane an odd number >= 1 of crossings
    Lagrangian, ///< Lagrangian relaxation of the per-city balance
    Search,    ///< exhaustive search over role configurations with exact schedules
    Balanced,  ///< cheapest balanced role configuration
    Odd,       ///< one plane, under (H): cheapest odd multiset of 2t - 1 landings
               ///< weighing d + dbar. Exact
};

/// Bounds computed at a gap's level, for statistics. kInfCost when no
/// configuration fits. Lagrangian and balanced bounds are cached per level, so
/// `target` may come from an earlier left end of the gap.
struct GapBounds
{
    Cost relaxed = 0;
    Cost roles = 0;
    struct Lagrangian
    {
        Cost target = 0;
        std::optional<Cost> value; ///< nothing when the dense knapsack exceeded its cell limit
    };
    std::optional<Lagrangian> lagrangian; ///< nothing: not attempted at this level
    struct Balanced
    {
        Cost target = kInfCost; ///< pruning target
        bool complete = false;  ///< false: state or work limit hit
        /// With `complete`: the optimum if below `target`, else `target`.
        Cost value = kInfCost;
        /// Heuristic schedule of an optimal configuration, if one was tried.
        std::optional<Time> scheduledMakespan;
        [[nodiscard]] bool exact() const noexcept { return complete && (value < target || isInf(target)); }
    };
    std::optional<Balanced> balanced; ///< nothing: not attempted at this level
    struct Search
    {
        GapSearch::Outcome outcome = GapSearch::Outcome::Incomplete;
        std::size_t configurations = 0;
    };
    std::optional<Search> search;
};

/// Certified bracket of the Pareto front. `upper` holds points of simulated
/// plans; gapLower[i] bounds the cost of every plan faster than
/// upper[i + 1].makespan, and closes the gap when it reaches upper[i].cost.
/// Price bounds are a last resort under (T); `price-central` bounds hold only
/// for central tables that agree with `priceCentral`.
struct BracketResult
{
    Front upper;
    std::vector<Plan> plans;            ///< plans[i] realises upper[i]
    Time fastestLower = 0;
    GapProof fastestProof = GapProof::Relaxed;
    Time fastestRelaxed = 0;
    WorkBound work;
    [[nodiscard]] bool fastestByWork() const;
    std::vector<Cost> gapLower;
    std::vector<GapProof> gapProof;
    std::vector<std::vector<Cost>> gapMultipliers; ///< multipliers of a Lagrangian proof
    /// Incomplete: the balanced program gave up. Unscheduled: it finished below
    /// the achieved cost but no schedule found fits in the gap.
    enum class OpenReason : std::uint8_t { None, Incomplete, Unscheduled };
    std::vector<OpenReason> openReason;
    std::vector<std::optional<PriceProof>> gapPrice;
    std::optional<PriceProof> fastestPrice;
    /// Only set by applySplits; the solver does not search for trees.
    std::vector<std::optional<SplitProof>> gapSplit;
    [[nodiscard]] bool bySplit(std::size_t i) const { return i < gapSplit.size() && gapSplit[i].has_value(); }
    /// Per gap: gapPrice[i] is verified on `priceCentral`, not on the least table.
    std::vector<char> gapPriceCentral;
    bool fastestPriceCentral = false;
    /// Sorted, i < j, with the instance's durations. A certificate lists exactly these.
    std::vector<CentralEntry> priceCentral;
    [[nodiscard]] bool usesPriceCentral() const;
    struct PriceStats
    {
        bool searched = false;
        int gapsTried = 0;
        int gapsCertified = 0;
        int gapsSkipped = 0;          ///< beyond the size caps
        bool fastestTried = false;
        bool fastestCertified = false;
        bool fastestSkipped = false;
        int outOfTime = 0;            ///< targets not searched: --refine-seconds had run out
        std::uint64_t iterations = 0;
        std::uint64_t evaluations = 0;
        int programSearches = 0;
        int programCertified = 0;
        int programWithoutPrices = 0;
        int programUnfinished = 0;
        std::uint64_t pivots = 0;
        double seconds = 0;
        /// Prices from the central-table program that also verify on the least
        /// table count above, not here. centralSeconds is not in `seconds`.
        bool centralSearched = false;
        int centralGapsTried = 0;
        int centralGapsCertified = 0;
        bool centralFastestTried = false;
        bool centralFastestCertified = false;
        std::uint64_t centralPivots = 0;
        std::uint64_t centralEvaluations = 0;
        std::uint64_t centralListEvaluations = 0;
        int centralPairs = 0;
        int centralListed = 0;
        double centralSeconds = 0;
    } price;
    std::vector<GapBounds> gapBounds;
    /// Run configurations (t = p + 1, table violating (A1-NS)) add simulated
    /// points, never bounds.
    struct RunStats
    {
        bool applied = false;
        std::uint64_t timetables = 0;
        bool complete = true;         ///< finished within SolveOptions::runWork
        int routeCities = 0;          ///< every return route through at most this many cities was enumerated
        std::uint64_t rejected = 0;   ///< simulation did not confirm the point (expected 0)
    } run;
    std::vector<char> runPoint;
    /// Thread configurations (t >= p + 2, table violating (A1-NS)) add
    /// simulated points where no bound certifies; bounds are then recomputed on
    /// the new gaps.
    struct ThreadStats
    {
        bool applied = false;
        bool searched = false;
        bool fastestTarget = false;
        int gapTargets = 0;
        std::uint64_t routeSets = 0;
        std::uint64_t timetables = 0; ///< relaxed and exact
        std::uint64_t work = 0;       ///< units of SolveOptions::threadWork
        bool complete = true;
        int routeCities = 0;          ///< every route set through at most this many cities in total was searched to its end
        std::uint64_t setsCut = 0;    ///< cut at SolveOptions::threadSetWork
        bool workCut = false;         ///< stopped at SolveOptions::threadWork
        std::uint64_t rejected = 0;   ///< simulation did not confirm the point (expected 0)
        double seconds = 0;           ///< includes recomputing the bounds
    } thread;
    std::vector<char> threadPoint;
    std::vector<char> centralFlights; ///< per point: its plan flies between two central cities
    /// A certificate cannot state such a plan (makeBracketCertificate throws).
    [[nodiscard]] bool fliesCentral() const;
    [[nodiscard]] bool exact() const;
    [[nodiscard]] bool onePlane() const;
    /// "H" for a one-plane result, otherwise "A1-NS"; the certificate says
    /// "T+AL" when only (T) with aligned durations holds.
    [[nodiscard]] std::vector<std::string> assumptions() const;
    SolveStats stats;
};

/// (H): d_c(i, j) >= |d_i - d_j| for every central flight. Certificate token.
inline constexpr const char* kHubTrianglesCI = "H";

/// One plane, and central flights that satisfy (H).
[[nodiscard]] bool onePlaneRoute(const Instance& instance);

/// Exact front for one plane under (H), as a bracket closed by GapProof::Odd.
/// Throws std::invalid_argument unless onePlaneRoute(instance).
[[nodiscard]] BracketResult solveOnePlane(const Instance& instance, const SolveOptions& options = {});

/// For symmetric instances prefer solveFront, which is exact.
[[nodiscard]] BracketResult solveBracket(const Instance& instance, const SolveOptions& options = {});

/// Each uncertified gap gets the first tree of `proofs` that verifies at its
/// level and reaches upper[i].cost. No-op unless (T) holds. Returns the number
/// of gaps certified.
std::size_t applySplits(const Instance& instance, BracketResult& result, const std::vector<SplitProof>& proofs);
} // namespace zeno
