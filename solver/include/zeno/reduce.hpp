#pragma once

#include <zeno/instance.hpp>

#include <vector>

namespace zeno
{
/// Dominated cities removed, durations divided by their gcd g. A plan at
/// level T has makespan makespanPerLevel * T: symmetric instances count
/// half-loads, non-symmetric ones full loads with role weights.
struct ReducedInstance
{
    std::vector<Time> d;        ///< scaled C_I-side durations (strictly increasing when symmetric)
    std::vector<Time> dbar;     ///< scaled C_G-side durations (equal to d when symmetric)
    std::vector<Cost> c;        ///< costs (strictly decreasing when symmetric)
    std::vector<int> original;  ///< index of a representative original city
    std::vector<Time> fill, drop, pick, low; ///< role weights in level units
    std::vector<int> byDrop, byPick;          ///< cities by increasing drop / pick weight
    Time scale = 1;             ///< g
    Time makespanPerLevel = 2;  ///< 2g (symmetric) or g
    bool symmetric = true;
    int t = 0, p = 0;

    [[nodiscard]] int n() const noexcept { return static_cast<int>(d.size()); }
    [[nodiscard]] int landings() const noexcept { return 2 * t - p; }
    [[nodiscard]] int maxGroup() const noexcept { return landings() - p + 1; }
    /// A plan has at most t - p links.
    [[nodiscard]] int maxTree() const noexcept { return p < t - p + 1 ? p : t - p + 1; }
    /// Exact for symmetric instances.
    [[nodiscard]] Time lowestLevel() const noexcept;
    /// A level that reaches the cheapest cost s * c_min.
    [[nodiscard]] Time highestLevel() const noexcept;
    /// The fastest among the cheapest.
    [[nodiscard]] int cheapest() const noexcept;
};

/// Requires a valid instance.
[[nodiscard]] ReducedInstance reduce(const Instance& instance);
} // namespace zeno
