#pragma once

#include <zeno/instance.hpp>
#include <zeno/plan.hpp>

#include <cstdint>
#include <vector>

namespace zeno
{
// Run configurations: plans for p planes and t = p + 1 passengers that may fly
// between central cities. Every plan returned is checked by checkPlan; no
// bound comes from this file.
struct RunConfigOptions
{
    // Timetables solved plus route extensions tried. Deterministic: no clock.
    std::uint64_t work = 2'000'000;
};

struct RunPoint
{
    FrontPoint point;
    Plan plan;
    bool central = false; // flies between two central cities
};

struct RunConfigResult
{
    // Pareto set minus points weakly dominated by `known`, by increasing makespan.
    std::vector<RunPoint> points;
    std::uint64_t evaluated = 0;
    bool complete = true;
    // Routes through at most this many cities were all enumerated; n when complete.
    int routeCities = 0;
    // Plans checkPlan rejected; expected 0.
    std::uint64_t rejected = 0;
};

// Non-symmetric, t = p + 1, p >= 2, central table violating (A1-NS).
[[nodiscard]] bool runConfigurationsApply(const Instance& instance);

// Throws std::invalid_argument unless t = p + 1.
[[nodiscard]] RunConfigResult runConfigurations(const Instance& instance, const Front& known, const RunConfigOptions& options = {});
} // namespace zeno
