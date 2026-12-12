#pragma once

#include <zeno/types.hpp>

#include <compare>
#include <optional>
#include <vector>

namespace zeno
{
/// Symmetric, 0-based, zero diagonal.
using FlightTable = std::vector<std::vector<Time>>;

/// t passengers and p planes start in C_I and must all end in C_G; there is no
/// direct flight between C_I and C_G.
struct Instance
{
    std::vector<Time> d;    ///< durations C_I <-> i
    std::vector<Time> dbar; ///< durations C_G <-> i (equal to d when symmetric)
    std::vector<Cost> c;    ///< landing costs
    int t = 0;              ///< passengers
    int p = 0;              ///< planes
    /// Default: max(d_i, dbar_i) + max(d_j, dbar_j) + 100, which satisfies (A1).
    std::optional<FlightTable> central;

    [[nodiscard]] int n() const noexcept { return static_cast<int>(d.size()); }
    /// Minimum number of landings of a plan.
    [[nodiscard]] int landings() const noexcept { return 2 * t - p; }
    [[nodiscard]] bool symmetric() const { return d == dbar; }
    [[nodiscard]] Time centralFlight(int i, int j) const;

    /// Throws std::invalid_argument.
    void validate() const;
};

struct FrontPoint
{
    Cost cost = 0;
    Time makespan = 0;
    auto operator<=>(const FrontPoint&) const = default;
};

/// Sorted by increasing makespan.
using Front = std::vector<FrontPoint>;

[[nodiscard]] Front paretoFilter(std::vector<FrontPoint> points);
} // namespace zeno
