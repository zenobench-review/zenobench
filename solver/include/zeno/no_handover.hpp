#pragma once

#include <zeno/instance.hpp>
#include <zeno/one_plane.hpp>
#include <zeno/plan.hpp>

#include <cstdint>
#include <vector>

namespace zeno
{
/// Plans in which no passenger is carried by two different planes. Levels
/// here are makespans, not half makespans.
struct NoHandoverResult
{
    Front front;
    /// Filled only with `plans`.
    std::vector<std::vector<std::vector<int>>> groups;
    std::vector<Plan> plans;
    Time highestLevel = 0;          ///< (2t - p) * max_x w_x
    std::uint64_t evaluations = 0;  ///< levels at which E_odd was computed
};

/// Odd_{j+1}(u) = min over odd r <= u of G[r][level] + Odd_j(u - r).
[[nodiscard]] Cost oddPartitionCost(const OnePlaneTable& table, int planes, int landings, Time level);

[[nodiscard]] std::vector<std::vector<int>> oddPartition(const OnePlaneTable& table, int planes, int landings, Time level);

[[nodiscard]] Plan crossingPlan(const Instance& instance, const std::vector<std::vector<int>>& groups);

[[nodiscard]] bool hasHandover(const Plan& plan);

/// (H): d_c(i, j) >= |d_i - d_j| for all central i != j.
[[nodiscard]] bool hubTrianglesCI(const Instance& instance);

[[nodiscard]] NoHandoverResult solveNoHandover(const Instance& instance, unsigned threads = 0, bool plans = false);
} // namespace zeno
