#pragma once

#include <zeno/instance.hpp>
#include <zeno/one_plane.hpp>
#include <zeno/plan.hpp>
#include <zeno/reduce.hpp>

#include <array>
#include <cstddef>
#include <cstdint>
#include <optional>
#include <vector>

namespace zeno
{
/// __extension__ keeps -Wpedantic quiet about __int128.
__extension__ typedef unsigned __int128 RoleKey;

/// Per plane, reduced city indices. Drop-offs and pick-ups balance city by city.
struct RoleConfig
{
    std::vector<std::vector<int>> drops, picks, crossings;
};

/// DP over planes on the imbalance vector (drop-offs minus pick-ups per city).
/// The state space grows like (2n)^(t-p), hence the limits.
class BalancedRoles
{
public:
    /// With a finite `target`, value() is the optimum if below it, else the target.
    BalancedRoles(const ReducedInstance& r, const OnePlaneTable& fill, Time T, std::size_t stateLimit = 2'000'000,
                  std::size_t workLimit = 50'000'000, Cost target = kInfCost,
                  const std::vector<std::vector<Cost>>* remaining = nullptr, bool fast = false);

    [[nodiscard]] bool complete() const noexcept { return complete_; }
    [[nodiscard]] Cost value() const noexcept { return value_; }
    [[nodiscard]] bool optimal() const noexcept { return complete_ && value_ < target_; }
    /// Requires complete() and a finite value.
    [[nodiscard]] RoleConfig reconstruct() const;

private:
    struct Option
    {
        std::vector<int> delta; ///< per city
        Time load = 0;
        Cost cost = 0;
        int landings = 0;
    };
    struct Entry
    {
        Cost cost;
        int option, crossings; ///< last plane: option index and number of crossings
        std::size_t parent;    ///< state index in the previous layer
    };

    const ReducedInstance& r_;
    const OnePlaneTable& fill_;
    Time T_;
    Cost target_;
    std::vector<Option> options_;
    std::vector<std::vector<RoleKey>> keys_; ///< per layer: packed (imbalance, landings)
    std::vector<std::vector<Entry>> layers_;
    bool complete_ = true;
    Cost value_ = kInfCost;
    std::size_t final_ = 0;
};

/// Loads add up to fill(X), so the largest plane carries at least fill(X) / p.
class RoleRelaxation
{
public:
    RoleRelaxation(const ReducedInstance& r, Time maxLevel);
    [[nodiscard]] Cost bound(Time T) const;
    [[nodiscard]] Cost oddGroup(int m, Time T) const;
    [[nodiscard]] Time maxLevel() const noexcept { return maxLevel_; }

private:
    struct Stair
    {
        Time load = 0;
        Cost cost = 0;
    };
    const ReducedInstance& r_;
    Time maxLevel_;
    std::vector<std::array<std::vector<Stair>, 2>> stairs_; ///< per m and crossing parity
    OnePlaneTable total_;                                    ///< s landings, fill weights, level p * T
};

/// remaining[q][j]: lower bound on q more planes carrying j more landings.
[[nodiscard]] std::vector<std::vector<Cost>> remainingPlanesBound(const ReducedInstance& r, const RoleRelaxation& roles, Time T);

/// numeric_limits<Cost>::min() when the knapsack would exceed `cellLimit` cells.
[[nodiscard]] Cost lagrangianValue(const ReducedInstance& r, Time T, const std::vector<Cost>& mu,
                                   std::size_t cellLimit = std::size_t{1} << 24);

struct LagrangianBound
{
    Cost value = 0;
    std::vector<Cost> multipliers;
};

[[nodiscard]] LagrangianBound lagrangianRoles(const ReducedInstance& r, Time T, Cost target, int iterations = 60,
                                              std::size_t cellLimit = std::size_t{1} << 24);

/// Local search: the plan is checked but not always the best schedule.
[[nodiscard]] std::optional<Plan> scheduleRoles(const Instance& instance, const ReducedInstance& r, const RoleConfig& config,
                                                std::size_t budget = 20000);
} // namespace zeno
