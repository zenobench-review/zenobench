#include <zeno/ns.hpp>

#include <zeno/breakpoints.hpp>
#include <zeno/forest.hpp>
#include <zeno/no_handover.hpp>
#include <zeno/one_plane.hpp>
#include <zeno/parallel.hpp>
#include <zeno/reduce.hpp>
#include <zeno/ns_search.hpp>
#include <zeno/roles.hpp>
#include <zeno/run_configs.hpp>
#include <zeno/thread_configs.hpp>

#include <algorithm>
#include <array>
#include <chrono>
#include <cmath>
#include <iterator>
#include <limits>
#include <map>
#include <optional>
#include <set>
#include <mutex>
#include <stdexcept>
#include <string>

namespace zeno
{
namespace
{
/// Smallest level in [lo, hi] at which the non-increasing f is finite (f(hi) finite).
template<class F>
Time firstFinite(Time lo, Time hi, F f)
{
    while(lo < hi)
    {
        const Time mid = lo + (hi - lo) / 2;
        if(isInf(f(mid)))
            lo = mid + 1;
        else
            hi = mid;
    }
    return lo;
}
} // namespace

bool BracketResult::fastestByWork() const
{
    return !upper.empty() && work.bound == upper.front().makespan;
}

bool BracketResult::exact() const
{
    if(upper.empty() || !(fastestLower == upper.front().makespan || fastestByWork() || fastestPrice))
        return false;
    for(std::size_t i = 0; i < gapProof.size(); ++i)
        if(gapProof[i] == GapProof::Open && !(i < gapPrice.size() && gapPrice[i]) && !bySplit(i))
            return false;
    return true;
}

std::size_t applySplits(const Instance& instance, BracketResult& result, const std::vector<SplitProof>& proofs)
{
    result.gapSplit.assign(result.gapProof.size(), std::nullopt);
    if(proofs.empty() || result.onePlane())
        return 0;
    const FlightAssumptions flights = checkFlights(instance);
    if(!flights.hubTriangles)
        return 0;
    const bool dominated = flights.schedDominated();
    std::size_t certified = 0;
    for(std::size_t i = 0; i < result.gapProof.size(); ++i)
    {
        const bool proved = result.gapProof[i] == GapProof::Relaxed || (dominated && result.gapProof[i] != GapProof::Open);
        if(proved || (i < result.gapPrice.size() && result.gapPrice[i]))
            continue;
        for(const SplitProof& proof : proofs)
        {
            if(proof.level != result.upper[i + 1].makespan - 1)
                continue;
            const SplitEvaluation e = evaluateSplit(instance, proof);
            if(e.verified && e.bound >= result.upper[i].cost)
            {
                result.gapSplit[i] = proof;
                ++certified;
                break;
            }
        }
    }
    return certified;
}

bool BracketResult::usesPriceCentral() const
{
    return fastestPriceCentral || std::ranges::any_of(gapPriceCentral, [](char c) { return c != 0; });
}

bool BracketResult::fliesCentral() const
{
    return std::ranges::any_of(centralFlights, [](char c) { return c != 0; });
}

bool BracketResult::onePlane() const
{
    return fastestProof == GapProof::Odd && std::ranges::all_of(gapProof, [](GapProof g) { return g == GapProof::Odd; });
}

std::vector<std::string> BracketResult::assumptions() const
{
    if(onePlane())
        return {kHubTrianglesCI};
    const auto needsA1 = [](GapProof g) { return g != GapProof::Open && g != GapProof::Relaxed; };
    std::vector<std::string> out;
    if(needsA1(fastestProof) || std::ranges::any_of(gapProof, needsA1))
        out.push_back("A1-NS");
    return out;
}

bool onePlaneRoute(const Instance& instance)
{
    return instance.p == 1 && hubTrianglesCI(instance);
}

BracketResult solveOnePlane(const Instance& instance, const SolveOptions& options)
{
    instance.validate();
    if(!onePlaneRoute(instance))
        throw std::invalid_argument("solveOnePlane: the instance needs one plane and central flights that satisfy the hub triangles through C_I (H)");
    const auto start = std::chrono::steady_clock::now();
    const NoHandoverResult nh = solveNoHandover(instance, options.threads, options.plans);
    if(nh.front.empty())
        throw std::logic_error("solveOnePlane: empty front");
    BracketResult result;
    result.upper = nh.front;
    result.plans = nh.plans;
    const std::size_t gaps = result.upper.size() - 1;
    // No plan is faster than the first point; a plan faster than point i + 1 costs at least cost_i.
    result.fastestLower = result.upper.front().makespan;
    result.fastestProof = GapProof::Odd;
    result.work = workBound(instance);
    result.gapProof.assign(gaps, GapProof::Odd);
    for(std::size_t i = 0; i < gaps; ++i)
        result.gapLower.push_back(result.upper[i].cost);
    result.gapMultipliers.assign(gaps, {});
    result.openReason.assign(gaps, BracketResult::OpenReason::None);
    result.gapPrice.assign(gaps, std::nullopt);
    result.gapPriceCentral.assign(gaps, 0);
    result.runPoint.assign(result.upper.size(), 0);
    result.centralFlights.assign(result.upper.size(), 0);
    // Statistics only; they certify nothing here.
    const ReducedInstance r = reduce(instance);
    const Time maxLevel = std::max<Time>((result.upper.back().makespan - 1) / r.makespanPerLevel, 0);
    const OnePlaneTable Glow(r.low, r.c, r.maxGroup(), maxLevel, options.table, options.switches.tableMerge);
    const RoleRelaxation roles(r, maxLevel);
    const auto relaxedAt = [&](Time T) { return T < 0 ? kInfCost : relaxedCost(r, Glow, T); };
    result.fastestRelaxed = isInf(relaxedAt(maxLevel)) ? result.upper.back().makespan : r.makespanPerLevel * firstFinite(0, maxLevel, relaxedAt);
    result.gapBounds.assign(gaps, {});
    for(std::size_t i = 0; i < gaps; ++i)
    {
        const Time T = (result.upper[i + 1].makespan - 1) / r.makespanPerLevel;
        result.gapBounds[i].relaxed = relaxedAt(T);
        result.gapBounds[i].roles = roles.bound(T);
    }
    auto& stats = result.stats;
    stats.lowestLevel = r.lowestLevel();
    stats.highestLevel = r.highestLevel();
    stats.scale = r.scale;
    stats.reducedCities = r.n();
    stats.maxTree = 1;
    stats.levels = static_cast<std::uint64_t>(stats.highestLevel - stats.lowestLevel + 1);
    stats.exactCalls = nh.evaluations;
    stats.secondsExact = std::chrono::duration<double>(std::chrono::steady_clock::now() - start).count();
    return result;
}

BracketResult solveBracket(const Instance& instance, const SolveOptions& options)
{
    instance.validate();
    if(options.switches.onePlane && onePlaneRoute(instance))
        return solveOnePlane(instance, options);
    setThreadPool(options.switches.threadPool);
    const auto start = std::chrono::steady_clock::now();
    const unsigned threads = workerCount(options.threads);
    // Two orientations: every plane picks up at most once, or (mirrored, reversed) drops off at most once.
    const Instance mirror = mirrored(instance);
    const ReducedInstance r = reduce(instance);
    const ReducedInstance rm = reduce(mirror);
    const Time lo = r.lowestLevel(), hi = r.highestLevel();
    const OnePlaneTable G(r.fill, r.c, r.maxGroup(), hi, options.table, options.switches.tableMerge);
    const OnePlaneTable Gm(rm.fill, rm.c, rm.maxGroup(), hi, options.table, options.switches.tableMerge);
    const int Q = r.maxTree();

    BracketResult result;
    // The only bound that reads the central flights; used only for the fastest point.
    result.work = workBound(instance);
    auto& stats = result.stats;
    stats.lowestLevel = lo;
    stats.highestLevel = hi;
    stats.scale = r.scale;
    stats.reducedCities = r.n();
    stats.maxTree = Q;
    stats.levels = static_cast<std::uint64_t>(hi - lo + 1);

    std::mutex mutex;
    const auto upperAt = [&](Time T) {
        LevelStats work;
        const Cost u = std::min(forestCost(r, G, T, Q, &work), forestCost(rm, Gm, T, Q, &work));
        const std::scoped_lock lock(mutex);
        ++stats.exactCalls;
        stats.work.states += work.states;
        stats.work.relaxations += work.relaxations;
        return u;
    };

    const Time first = firstFinite(lo, hi, upperAt);
    const auto points = breakpoints(first, upperAt(first), hi, upperAt(hi), upperAt, threads);
    std::vector<FrontPoint> achieved(points.size());
    std::vector<Plan> plans(points.size());
    parallelFor(points.size(), threads, [&](std::size_t i) {
        const auto [T, cost] = points[i];
        const ForestProgram direct(r, G, T, Q);
        Plan plan;
        if(direct.value() == cost)
            plan = buildPlan(instance, r, direct.reconstruct());
        else
        {
            const ForestProgram reversed(rm, Gm, T, Q);
            if(reversed.value() != cost)
                throw std::logic_error("solveBracket: no orientation realises a breakpoint");
            plan = mirrorPlan(buildPlan(mirror, rm, reversed.reconstruct()), instance.n());
        }
        const PlanCheck check = checkPlan(instance, plan);
        if(!check.ok || check.cost != cost)
            throw std::logic_error("solveBracket: a forest plan fails its check: " + (check.ok ? std::string("cost") : check.error));
        achieved[i] = {check.cost, check.makespan};
        plans[i] = std::move(plan);
    });
    // Waiting can delay a plan past its level, so filter the simulated points.
    std::vector<std::pair<FrontPoint, Plan>> candidates;
    for(std::size_t i = 0; i < achieved.size(); ++i)
        candidates.emplace_back(achieved[i], std::move(plans[i]));
    const auto rebuildUpper = [&] {
        std::vector<FrontPoint> pts;
        for(const auto& c : candidates)
            pts.push_back(c.first);
        result.upper = paretoFilter(pts);
    };
    rebuildUpper();

    // Lower bounds on tables covering every gap level.
    const Time maxLevel = std::max(hi, (result.upper.back().makespan - 1) / r.makespanPerLevel);
    const OnePlaneTable Glow(r.low, r.c, r.maxGroup(), maxLevel, options.table, options.switches.tableMerge);
    const OnePlaneTable Gfill(r.fill, r.c, r.maxGroup(), maxLevel, options.table, options.switches.tableMerge);
    const RoleRelaxation roles(r, maxLevel);
    const auto relaxedAt = [&](Time T) { return T < 0 ? kInfCost : relaxedCost(r, Glow, T); };
    const auto rolesAt = [&](Time T) { return roles.bound(T); };
    const Time fastestRelaxed = firstFinite(0, maxLevel, relaxedAt);
    const Time fastestRoles = firstFinite(fastestRelaxed, maxLevel, rolesAt);
    result.fastestLower = result.fastestRelaxed = r.makespanPerLevel * fastestRelaxed;
    if(r.makespanPerLevel * fastestRoles > result.fastestLower)
    {
        result.fastestLower = r.makespanPerLevel * fastestRoles;
        result.fastestProof = GapProof::Roles;
    }
    const auto gapLevel = [&](std::size_t i) { return (result.upper[i + 1].makespan - 1) / r.makespanPerLevel; };
    std::vector<Cost> gapRelaxed, gapRoles;
    const auto boundGaps = [&] {
        const std::size_t gaps = result.upper.size() - 1;
        result.gapLower.assign(gaps, 0);
        result.gapProof.assign(gaps, GapProof::Open);
        result.gapMultipliers.assign(gaps, {});
        gapRelaxed.assign(gaps, 0);
        gapRoles.assign(gaps, 0);
        parallelFor(gaps, threads, [&](std::size_t i) {
            const Cost relaxed = relaxedAt(gapLevel(i));
            const Cost byRoles = rolesAt(gapLevel(i));
            gapRelaxed[i] = relaxed;
            gapRoles[i] = byRoles;
            result.gapLower[i] = std::max(relaxed, byRoles);
            if(relaxed >= result.upper[i].cost)
                result.gapProof[i] = GapProof::Relaxed;
            else if(byRoles >= result.upper[i].cost)
                result.gapProof[i] = GapProof::Roles;
        });
    };
    boundGaps();

    struct Balanced
    {
        bool complete = false;
        Cost value = kInfCost;
        Cost lagrange = std::numeric_limits<Cost>::min(); ///< Lagrangian bound, when computed
        std::vector<Cost> multipliers;                     ///< and the multipliers that give it
        std::optional<std::pair<FrontPoint, Plan>> scheduled;
        bool lagrangeRan = false, balancedRan = false;
        Cost lagrangeTarget = 0, balancedTarget = kInfCost;
    };
    std::map<Time, Balanced> cache;
    std::set<std::pair<Cost, Time>> searched, closedBySearch;
    std::map<std::pair<Cost, Time>, GapBounds::Search> searches;
    const auto balancedAt = [&](Time T) -> const Balanced& {
        return cache.at(T);
    };
    const auto refineUntil = std::chrono::steady_clock::now() +
                             std::chrono::duration_cast<std::chrono::steady_clock::duration>(std::chrono::duration<double>(options.refineSeconds));
    // Proofs for a gap's level or its two ends carry over after the gaps are recomputed.
    const auto reapply = [&] {
        result.gapMultipliers.resize(result.gapProof.size());
        for(std::size_t i = 0; i < result.gapProof.size(); ++i)
        {
            if(result.gapProof[i] != GapProof::Open)
                continue;
            if(closedBySearch.contains({result.upper[i].cost, result.upper[i + 1].makespan}))
            {
                result.gapProof[i] = GapProof::Search;
                result.gapLower[i] = std::max(result.gapLower[i], result.upper[i].cost);
                continue;
            }
            const auto it = cache.find(gapLevel(i));
            if(it == cache.end())
                continue;
            const Balanced& b = it->second;
            if(b.lagrange > std::numeric_limits<Cost>::min())
                result.gapLower[i] = std::max(result.gapLower[i], b.lagrange);
            if(b.lagrange >= result.upper[i].cost)
            {
                result.gapProof[i] = GapProof::Lagrangian;
                result.gapMultipliers[i] = b.multipliers;
            }
            else if(b.complete)
            {
                result.gapLower[i] = std::max(result.gapLower[i], b.value);
                if(b.value >= result.upper[i].cost)
                    result.gapProof[i] = GapProof::Balanced;
            }
        }
    };
    const auto refine = [&] {
    for(int round = 0; round < 64 && std::chrono::steady_clock::now() < refineUntil; ++round)
    {
        std::vector<Time> wanted;
        if(result.fastestLower < result.upper.front().makespan)
            wanted.push_back((result.upper.front().makespan - 1) / r.makespanPerLevel);
        for(std::size_t i = 0; i < result.gapProof.size(); ++i)
            if(result.gapProof[i] == GapProof::Open)
                wanted.push_back(gapLevel(i));
        std::ranges::sort(wanted);
        wanted.erase(std::unique(wanted.begin(), wanted.end()), wanted.end());
        std::erase_if(wanted, [&](Time T) { return cache.contains(T); });
        // Lagrangian first: polynomial, and enough for most gaps.
        std::map<Time, Cost> target;
        for(std::size_t i = 0; i < result.gapProof.size(); ++i)
            if(result.gapProof[i] == GapProof::Open)
                target[gapLevel(i)] = std::max(target[gapLevel(i)], result.upper[i].cost);
        std::vector<Balanced> computed(wanted.size());
        parallelFor(wanted.size(), threads, [&](std::size_t k) {
            if(std::chrono::steady_clock::now() >= refineUntil)
                return; // out of time: the level stays incomplete
            if(const auto it = target.find(wanted[k]); it != target.end())
            {
                LagrangianBound lagrange = lagrangianRoles(r, wanted[k], it->second);
                computed[k].lagrangeRan = true;
                computed[k].lagrangeTarget = it->second;
                computed[k].lagrange = lagrange.value;
                computed[k].multipliers = std::move(lagrange.multipliers);
                if(computed[k].lagrange >= it->second)
                {
                    computed[k].complete = false; // not the optimum, only a bound
                    return;
                }
            }
            const Time T = wanted[k];
            const auto remaining = remainingPlanesBound(r, roles, T);
            const auto it = target.find(T);
            const BalancedRoles program(r, Gfill, T, options.roleStates, options.roleWork, it == target.end() ? kInfCost : it->second, &remaining,
                                        options.switches.roleDp);
            Balanced& b = computed[k];
            b.balancedRan = true;
            b.balancedTarget = it == target.end() ? kInfCost : it->second;
            b.complete = program.complete();
            b.value = program.value();
            if(!program.optimal() || isInf(b.value))
                return;
            if(auto plan = scheduleRoles(instance, r, program.reconstruct()))
            {
                const PlanCheck check = checkPlan(instance, *plan);
                b.scheduled.emplace(FrontPoint{check.cost, check.makespan}, std::move(*plan));
            }
        });
        for(std::size_t k = 0; k < wanted.size(); ++k)
            cache.emplace(wanted[k], std::move(computed[k]));
        stats.exactCalls += wanted.size();

        bool added = false;
        const auto offer = [&](const Balanced& b, Time below) {
            if(b.scheduled && b.scheduled->first.makespan < below &&
               std::ranges::none_of(candidates, [&](const auto& c) { return c.first == b.scheduled->first; }))
            {
                candidates.push_back(*b.scheduled);
                added = true;
            }
        };
        if(result.fastestLower < result.upper.front().makespan)
        {
            const Balanced& b = balancedAt((result.upper.front().makespan - 1) / r.makespanPerLevel);
            if(b.complete && isInf(b.value))
            {
                result.fastestLower = result.upper.front().makespan;
                result.fastestProof = GapProof::Balanced;
            }
            else
                offer(b, result.upper.front().makespan);
        }
        result.gapMultipliers.resize(result.gapProof.size());
        for(std::size_t i = 0; i < result.gapProof.size(); ++i)
        {
            if(result.gapProof[i] != GapProof::Open)
                continue;
            const Balanced& b = balancedAt(gapLevel(i));
            if(b.lagrange > std::numeric_limits<Cost>::min())
                result.gapLower[i] = std::max(result.gapLower[i], b.lagrange);
            if(b.lagrange >= result.upper[i].cost)
            {
                result.gapProof[i] = GapProof::Lagrangian;
                result.gapMultipliers[i] = b.multipliers;
                continue;
            }
            if(!b.complete)
                continue;
            result.gapLower[i] = std::max(result.gapLower[i], b.value);
            if(b.value >= result.upper[i].cost)
                result.gapProof[i] = GapProof::Balanced;
            else
                offer(b, result.upper[i + 1].makespan);
        }
        if(!added)
        {
            std::vector<std::pair<std::size_t, Time>> todo; // (gap index or npos for the fastest point, level)
            constexpr std::size_t fastest = static_cast<std::size_t>(-1);
            if(result.fastestLower < result.upper.front().makespan)
                todo.emplace_back(fastest, (result.upper.front().makespan - 1) / r.makespanPerLevel);
            for(std::size_t i = 0; i < result.gapProof.size(); ++i)
                if(result.gapProof[i] == GapProof::Open && !searched.contains({result.upper[i].cost, result.upper[i + 1].makespan}))
                    todo.emplace_back(i, gapLevel(i));
            std::vector<GapSearch> outcomes(todo.size());
            std::vector<char> ran(todo.size(), 0);
            parallelFor(todo.size(), threads, [&](std::size_t k) {
                if(std::chrono::steady_clock::now() >= refineUntil)
                {
                    outcomes[k].outcome = GapSearch::Outcome::Incomplete;
                    return;
                }
                ran[k] = 1;
                const auto [i, T] = todo[k];
                const Cost below = i == fastest ? kInfCost : result.upper[i].cost;
                const Time makespanBelow = i == fastest ? result.upper.front().makespan : result.upper[i + 1].makespan;
                outcomes[k] = searchGap(instance, r, Gfill, roles, T, below, makespanBelow, options.searchWork, refineUntil,
                                        options.switches.gapSearch, options.switches.scheduleSearch);
            });
            for(std::size_t k = 0; k < todo.size(); ++k)
            {
                const auto i = todo[k].first;
                const GapSearch& g = outcomes[k];
                if(i != fastest)
                {
                    searched.insert({result.upper[i].cost, result.upper[i + 1].makespan});
                    if(ran[k])
                        searches[{result.upper[i].cost, result.upper[i + 1].makespan}] = {g.outcome, g.configurations};
                }
                if(g.outcome == GapSearch::Outcome::Found && std::ranges::none_of(candidates, [&](const auto& c) { return c.first == g.found->first; }))
                {
                    candidates.push_back(*g.found);
                    added = true;
                }
                else if(g.outcome == GapSearch::Outcome::Closed)
                {
                    if(i == fastest)
                    {
                        result.fastestLower = result.upper.front().makespan;
                        result.fastestProof = GapProof::Search;
                    }
                    else
                    {
                        result.gapProof[i] = GapProof::Search;
                        result.gapLower[i] = std::max(result.gapLower[i], result.upper[i].cost);
                        closedBySearch.insert({result.upper[i].cost, result.upper[i + 1].makespan});
                    }
                }
            }
            stats.exactCalls += todo.size();
        }
        if(!added)
            break;
        rebuildUpper();
        boundGaps();
        reapply();
    }
    };
    refine();

    // Run configurations (t = p + 1, central table violating (A1-NS)). They only add points.
    std::set<FrontPoint> runPoints, centralPoints;
    if(options.switches.runConfigs && runConfigurationsApply(instance))
    {
        auto& rs = result.run;
        rs.applied = true;
        RunConfigResult found = runConfigurations(instance, result.upper, RunConfigOptions{options.runWork});
        rs.timetables = found.evaluated;
        rs.complete = found.complete;
        rs.routeCities = found.routeCities;
        rs.rejected = found.rejected;
        for(RunPoint& point : found.points)
        {
            runPoints.insert(point.point);
            if(point.central)
                centralPoints.insert(point.point);
            candidates.emplace_back(point.point, std::move(point.plan));
        }
        if(!found.points.empty())
        {
            rebuildUpper();
            boundGaps();
            reapply();
            refine();
        }
    }

    // Price bound under (T), verified on the least table (T) allows.
    // Fractional LP optimum per gap; only directs the thread-configuration search.
    std::vector<double> gapFraction;
    // Price proofs hold whatever points were added since, so a second pass restates them without searching.
    std::map<std::pair<Time, Cost>, std::pair<PriceProof, bool>> keptPrices;
    const auto prices = [&] {
    gapFraction.assign(result.gapProof.size(), 0.0);
    result.gapPrice.assign(result.gapProof.size(), std::nullopt);
    result.gapPriceCentral.assign(result.gapProof.size(), 0);
    result.fastestPrice.reset();
    result.fastestPriceCentral = false;
    result.priceCentral.clear();
    {
        const double seconds = result.price.seconds, centralSeconds = result.price.centralSeconds;
        result.price = {};
        result.price.seconds = seconds;
        result.price.centralSeconds = centralSeconds;
    }
    if(options.switches.priceBound && !instance.symmetric())
    {
        const FlightAssumptions flights = checkFlights(instance);
        if(flights.hubTriangles)
        {
            const auto priceStart = std::chrono::steady_clock::now();
            auto& ps = result.price;
            ps.searched = true;
            const bool dominated = flights.schedDominated();
            const auto proved = [&](GapProof proof) { return proof == GapProof::Relaxed || (dominated && proof != GapProof::Open); };
            constexpr std::size_t fastest = static_cast<std::size_t>(-1);
            std::vector<std::size_t> targets;
            const Time first = result.upper.front().makespan;
            if(!(result.fastestLower == first && proved(result.fastestProof)) && !result.fastestByWork() && first > 0)
                targets.push_back(fastest);
            for(std::size_t i = 0; i < result.gapProof.size(); ++i)
                if(!proved(result.gapProof[i]))
                    targets.push_back(i);
            std::vector<PriceSearch> found(targets.size());
            std::vector<char> late(targets.size(), 0);
            const auto levelOf = [&](std::size_t i) { return i == fastest ? first - 1 : result.upper[i + 1].makespan - 1; };
            const auto targetOf = [&](std::size_t i) { return i == fastest ? std::optional<Cost>{} : std::optional<Cost>{result.upper[i].cost}; };
            const auto keyOf = [&](std::size_t i) { return std::pair<Time, Cost>(levelOf(i), i == fastest ? Cost{-1} : result.upper[i].cost); };
            // Each LP starts from the previous gap's basis. One thread and no clock but the time limit, for determinism.
            std::vector<char> programmed(targets.size(), 0);
            for(std::size_t k = 0; k < targets.size(); ++k)
                if(const auto it = keptPrices.find(keyOf(targets[k])); it != keptPrices.end())
                {
                    programmed[k] = 1;
                    if(!it->second.second)
                        found[k].proof = it->second.first;
                }
            if(options.switches.priceProgram)
            {
                PricePrograms programs(instance);
                std::uint64_t remaining = options.priceProgramWork;
                for(std::size_t k = 0; k < targets.size() && std::chrono::steady_clock::now() < refineUntil; ++k)
                {
                    if(programmed[k])
                        continue; // a proof of an earlier pass
                    PriceProgram program = programs.solve(levelOf(targets[k]), targetOf(targets[k]), remaining / 2);
                    remaining -= std::min(remaining, program.work);
                    PriceSearch& f = found[k];
                    programmed[k] = 1;
                    f.program = program.ran;
                    f.pivots = program.pivots;
                    f.evaluations = program.evaluations;
                    f.programFinished = program.finished;
                    f.byProgram = program.proof.has_value();
                    f.proof = std::move(program.proof);
                    if(program.optimum && targets[k] != fastest)
                        gapFraction[targets[k]] = std::max(gapFraction[targets[k]], *program.optimum);
                }
            }
            PriceSearchOptions ascent;
            ascent.program = false;
            parallelFor(targets.size(), threads, [&](std::size_t k) {
                PriceSearch& f = found[k];
                if(f.proof || f.programFinished || keptPrices.contains(keyOf(targets[k])))
                    return;
                if(std::chrono::steady_clock::now() >= refineUntil)
                {
                    late[k] = !programmed[k];
                    return;
                }
                PriceSearch climbed = searchPrices(instance, levelOf(targets[k]), targetOf(targets[k]), ascent);
                f.iterations = climbed.iterations;
                f.evaluations += climbed.evaluations;
                f.skipped = climbed.skipped && !f.program;
                f.proof = std::move(climbed.proof);
            });
            for(std::size_t k = 0; k < targets.size(); ++k)
            {
                const std::size_t i = targets[k];
                PriceSearch& f = found[k];
                if(late[k])
                {
                    ++ps.outOfTime;
                    continue;
                }
                ps.iterations += static_cast<std::uint64_t>(f.iterations);
                ps.evaluations += static_cast<std::uint64_t>(f.evaluations);
                ps.pivots += static_cast<std::uint64_t>(f.pivots);
                ps.programSearches += f.program;
                ps.programCertified += f.byProgram;
                ps.programWithoutPrices += f.programFinished;
                ps.programUnfinished += f.program && !f.byProgram && !f.programFinished;
                if(i == fastest)
                {
                    ps.fastestTried = !f.skipped;
                    ps.fastestSkipped = f.skipped;
                    ps.fastestCertified = f.proof.has_value();
                    result.fastestPrice = std::move(f.proof);
                    continue;
                }
                ps.gapsTried += !f.skipped;
                ps.gapsSkipped += f.skipped;
                ps.gapsCertified += f.proof.has_value();
                result.gapPrice[i] = std::move(f.proof);
            }
            ps.seconds += std::chrono::duration<double>(std::chrono::steady_clock::now() - priceStart).count();

            // Same bound on the instance's own central table (switch price-central); the certificate lists the flights it uses.
            const std::vector<CentralEntry> table = centralTable(instance);
            const std::vector<PriceFlight> least = triLowerFlights(instance);
            bool longer = false;
            {
                const std::vector<PriceFlight> own = listedFlights(instance, table);
                for(std::size_t k = 0; k < own.size(); ++k)
                    longer = longer || own[k].duration != least[k].duration;
            }
            std::vector<std::size_t> left;
            for(std::size_t k = 0; k < targets.size(); ++k)
                if(!late[k] && !found[k].proof && !found[k].skipped)
                    left.push_back(k);
            if(options.switches.priceCentral && options.switches.priceProgram && longer && !left.empty())
            {
                const auto centralStart = std::chrono::steady_clock::now();
                ps.centralSearched = true;
                ps.centralPairs = static_cast<int>(table.size());
                PricePrograms programs(instance, PriceSearchOptions{}, table);
                std::uint64_t remaining = options.priceProgramWork;
                struct Central
                {
                    std::size_t target;
                    PriceProof proof;
                };
                std::vector<Central> proofs;
                for(std::size_t k : left)
                {
                    const std::size_t i = targets[k];
                    if(const auto it = keptPrices.find(keyOf(i)); it != keptPrices.end())
                    {
                        proofs.push_back({i, it->second.first});
                        continue;
                    }
                    if(std::chrono::steady_clock::now() >= refineUntil)
                        continue;
                    PriceProgram program = programs.solve(levelOf(i), targetOf(i), remaining / 2);
                    remaining -= std::min(remaining, program.work);
                    if(program.optimum && i != fastest)
                        gapFraction[i] = std::max(gapFraction[i], *program.optimum);
                    ps.centralPivots += static_cast<std::uint64_t>(program.pivots);
                    ps.centralEvaluations += static_cast<std::uint64_t>(program.evaluations);
                    if(i == fastest)
                        ps.centralFastestTried = program.ran;
                    else
                        ps.centralGapsTried += program.ran;
                    if(program.proof)
                        proofs.push_back({i, std::move(*program.proof)});
                }
                // Prices found on the instance's table may also verify on the least table, and then assume nothing.
                {
                    std::vector<Central> onListed;
                    for(Central& c : proofs)
                    {
                        const bool costs = c.target != fastest;
                        ++ps.centralListEvaluations;
                        const PriceEvaluation e = evaluatePrice(instance, c.proof, costs);
                        if(!(e.verified && (costs ? e.bound >= *targetOf(c.target) : e.infeasible)))
                        {
                            onListed.push_back(std::move(c));
                            continue;
                        }
                        if(c.target == fastest)
                        {
                            ps.fastestCertified = true;
                            result.fastestPrice = std::move(c.proof);
                        }
                        else
                        {
                            ++ps.gapsCertified;
                            result.gapPrice[c.target] = std::move(c.proof);
                        }
                    }
                    proofs = std::move(onListed);
                }
                if(!proofs.empty())
                {
                    // List the flights the plans fly, and drop any other pair every bound still verifies without.
                    std::vector<Plan> flown;
                    for(const FrontPoint& point : result.upper)
                        for(const auto& c : candidates)
                            if(c.first == point)
                            {
                                flown.push_back(c.second);
                                break;
                            }
                    const std::vector<CentralEntry> byPlans = centralFlightsOf(instance, flown);
                    const auto verified = [&](const std::vector<CentralEntry>& listed) {
                        for(const Central& c : proofs)
                        {
                            ++ps.centralListEvaluations;
                            const bool costs = c.target != fastest;
                            const PriceEvaluation e = evaluatePrice(instance, c.proof, costs, listed);
                            if(!e.verified || !(costs ? e.bound >= *targetOf(c.target) : e.infeasible))
                                return false;
                        }
                        return true;
                    };
                    std::uint64_t perPass = 0;
                    for(const Central& c : proofs)
                        perPass += (static_cast<std::uint64_t>(c.proof.level) + 1) * least.size();
                    constexpr std::uint64_t kListWork = 400'000'000;
                    std::uint64_t listWork = 0;
                    std::vector<CentralEntry> listed = table;
                    for(const CentralEntry& e : table)
                    {
                        if(std::ranges::find(byPlans, e) != byPlans.end())
                            continue;
                        if(listWork + perPass > kListWork)
                            break;
                        listWork += perPass;
                        std::vector<CentralEntry> without;
                        for(const CentralEntry& other : listed)
                            if(other != e)
                                without.push_back(other);
                        if(verified(without))
                            listed = std::move(without);
                    }
                    if(!verified(listed))
                        throw std::logic_error("solveBracket: a price bound of the instance's central table does not verify on the flights it lists");
                    if(listed.empty())
                        throw std::logic_error("solveBracket: a price bound that verifies on no listed flight was kept for the instance's table");
                    result.priceCentral = listed;
                    for(const CentralEntry& e : listed)
                        ps.centralListed += std::ranges::find(byPlans, e) == byPlans.end();
                    for(Central& c : proofs)
                        if(c.target == fastest)
                        {
                            ps.centralFastestCertified = true;
                            result.fastestPriceCentral = true;
                            result.fastestPrice = std::move(c.proof);
                        }
                        else
                        {
                            ++ps.centralGapsCertified;
                            result.gapPriceCentral[c.target] = 1;
                            result.gapPrice[c.target] = std::move(c.proof);
                        }
                }
                ps.centralSeconds += std::chrono::duration<double>(std::chrono::steady_clock::now() - centralStart).count();
            }
        }
    }
    };
    prices();

    // Thread configurations (t >= p + 2, central table violating (A1-NS)). They only add points; the bounds are then recomputed.
    std::set<FrontPoint> threadPoints;
    if(options.switches.threadConfigs && threadConfigurationsApply(instance))
    {
        const auto threadStart = std::chrono::steady_clock::now();
        auto& ts = result.thread;
        ts.applied = true;
        const bool dominated = checkFlights(instance).schedDominated();
        const auto proved = [&](GapProof proof) { return proof == GapProof::Relaxed || (dominated && proof != GapProof::Open); };
        const Time first = result.upper.front().makespan;
        const bool fastestKnown = (result.fastestLower == first && proved(result.fastestProof)) || result.fastestByWork() || result.fastestPrice;
        ThreadConfigOptions search;
        search.work = options.threadWork;
        search.setWork = options.threadSetWork;
        search.makespanFloor = std::max(result.work.bound, result.fastestRelaxed);
        if(proved(result.fastestProof))
            search.makespanFloor = std::max(search.makespanFloor, result.fastestLower);
        if(fastestKnown)
            search.makespanFloor = first;
        std::vector<ThreadTarget> targets;
        if(!fastestKnown && first > 0)
        {
            targets.push_back({first - 1, kInfCost, 0});
            ts.fastestTarget = true;
        }
        for(std::size_t i = 0; i < result.gapProof.size(); ++i)
            if(!proved(result.gapProof[i]) && !result.gapPrice[i])
            {
                const Cost fraction = static_cast<Cost>(std::ceil(gapFraction[i] - 1e-6));
                targets.push_back({result.upper[i + 1].makespan - 1, result.upper[i].cost - 1,
                                   std::max(dominated ? result.gapLower[i] : gapRelaxed[i], fraction)});
                ++ts.gapTargets;
            }
        if(!targets.empty())
        {
            ts.searched = true;
            ThreadConfigResult found = threadConfigurations(instance, targets, search);
            ts.routeSets = found.routeSets;
            ts.timetables = found.timetables;
            ts.work = found.work;
            ts.complete = found.complete;
            ts.routeCities = found.routeCities;
            ts.setsCut = found.setsCut;
            ts.workCut = found.workCut;
            ts.rejected = found.rejected;
            for(ThreadPoint& point : found.points)
            {
                threadPoints.insert(point.point);
                if(point.central)
                    centralPoints.insert(point.point);
                candidates.emplace_back(point.point, std::move(point.plan));
            }
            if(!found.points.empty())
            {
                if(result.fastestPrice)
                    keptPrices[{first - 1, Cost{-1}}] = {*result.fastestPrice, result.fastestPriceCentral};
                for(std::size_t i = 0; i < result.gapPrice.size(); ++i)
                    if(result.gapPrice[i])
                        keptPrices[{result.upper[i + 1].makespan - 1, result.upper[i].cost}] = {*result.gapPrice[i], result.gapPriceCentral[i] != 0};
                rebuildUpper();
                boundGaps();
                reapply();
                refine();
                prices();
            }
        }
        ts.seconds = std::chrono::duration<double>(std::chrono::steady_clock::now() - threadStart).count();
    }

    result.openReason.assign(result.gapProof.size(), BracketResult::OpenReason::None);
    for(std::size_t i = 0; i < result.gapProof.size(); ++i)
        if(result.gapProof[i] == GapProof::Open && !result.gapPrice[i])
        {
            const auto it = cache.find(gapLevel(i));
            const bool complete = it != cache.end() && it->second.complete;
            result.openReason[i] = complete ? BracketResult::OpenReason::Unscheduled : BracketResult::OpenReason::Incomplete;
        }
    result.gapBounds.assign(result.gapProof.size(), {});
    for(std::size_t i = 0; i < result.gapProof.size(); ++i)
    {
        GapBounds& out = result.gapBounds[i];
        out.relaxed = gapRelaxed[i];
        out.roles = gapRoles[i];
        if(const auto it = cache.find(gapLevel(i)); it != cache.end())
        {
            const Balanced& b = it->second;
            if(b.lagrangeRan)
                out.lagrangian = GapBounds::Lagrangian{b.lagrangeTarget, b.lagrange == std::numeric_limits<Cost>::min() ? std::nullopt : std::optional<Cost>(b.lagrange)};
            if(b.balancedRan)
                out.balanced = GapBounds::Balanced{b.balancedTarget, b.complete, b.value,
                                                   b.scheduled ? std::optional<Time>(b.scheduled->first.makespan) : std::nullopt};
        }
        if(const auto it = searches.find({result.upper[i].cost, result.upper[i + 1].makespan}); it != searches.end())
            out.search = it->second;
    }
    for(const FrontPoint& point : result.upper)
    {
        result.runPoint.push_back(runPoints.contains(point));
        result.threadPoint.push_back(threadPoints.contains(point));
        result.centralFlights.push_back(centralPoints.contains(point));
    }
    if(options.plans)
        for(const FrontPoint& point : result.upper)
            for(const auto& c : candidates)
                if(c.first == point)
                {
                    result.plans.push_back(c.second);
                    break;
                }
    stats.secondsExact = std::chrono::duration<double>(std::chrono::steady_clock::now() - start).count();
    return result;
}
} // namespace zeno
