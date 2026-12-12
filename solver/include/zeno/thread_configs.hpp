#pragma once

#include <zeno/instance.hpp>
#include <zeno/plan.hpp>

#include <cstdint>
#include <vector>

namespace zeno
{
// Thread configurations: plans for p planes and t = p + r passengers, r >= 1,
// that may fly between central cities. Every plan returned is checked by
// checkPlan; no bound comes from this file, and finding nothing proves nothing.

// Search region. A wrong costFloor loses points, never adds one.
struct ThreadTarget
{
    Time makespan = 0;
    Cost cost = kInfCost;
    Cost costFloor = 0;
};

struct ThreadConfigOptions
{
    // Route extensions, route sets and timetables. Deterministic: no clock.
    std::uint64_t work = 3'000'000;
    // Per route set; 0 means the whole limit.
    std::uint64_t setWork = 100'000;
    Time makespanFloor = 0;
};

struct ThreadPoint
{
    FrontPoint point;
    Plan plan;
    bool central = false; // flies between two central cities
};

struct ThreadConfigResult
{
    std::vector<ThreadPoint> points; // by increasing makespan
    std::uint64_t routeSets = 0;
    std::uint64_t timetables = 0;
    std::uint64_t work = 0;
    bool complete = true;
    // Route sets through at most this many cities were all searched; n r when complete.
    int routeCities = 0;
    std::uint64_t setsCut = 0;
    bool workCut = false;
    // Plans checkPlan rejected; expected 0.
    std::uint64_t rejected = 0;
};

// Non-symmetric, t >= p + 2, central table violating (A1-NS).
[[nodiscard]] bool threadConfigurationsApply(const Instance& instance);

// Throws std::invalid_argument unless t > p.
[[nodiscard]] ThreadConfigResult threadConfigurations(const Instance& instance, const std::vector<ThreadTarget>& targets,
                                                      const ThreadConfigOptions& options = {});
} // namespace zeno
