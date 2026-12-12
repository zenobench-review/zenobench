#pragma once

#include <zeno/one_plane.hpp>
#include <zeno/reduce.hpp>

#include <cstdint>
#include <vector>

namespace zeno
{
struct LevelStats
{
    std::uint64_t states = 0;      ///< DP cells written
    std::uint64_t relaxations = 0; ///< candidate transitions examined
};

/// The parent drops a passenger in parentCity and this plane picks it up.
struct ForestPlane
{
    std::vector<int> filler; ///< odd number of landings (reduced city indices)
    int parent = -1;         ///< plane index, -1 for a root
    int parentCity = -1;     ///< label of the edge to the parent
};

/// p planes; their groups form an admissible partition of the landings.
struct LinkForest
{
    std::vector<ForestPlane> planes;

    [[nodiscard]] std::vector<int> group(std::size_t k) const;
    [[nodiscard]] std::vector<std::size_t> children(std::size_t k) const;
};

/// With `bound`, the value is exact when it is at most `bound`, and above it otherwise.
struct ForestTuning
{
    Cost bound = kInfCost;
    bool merge = false;
};

/// Ignores admissibility, so a lower bound on E(T).
[[nodiscard]] Cost relaxedCost(const ReducedInstance& r, const OnePlaneTable& G, Time T, LevelStats* stats = nullptr,
                               const ForestTuning& tuning = {});

/// An upper bound on E(T), exact once maxTreePlanes >= ReducedInstance::maxTree().
class ForestProgram
{
public:
    ForestProgram(const ReducedInstance& r, const OnePlaneTable& G, Time T, int maxTreePlanes, LevelStats* stats = nullptr,
                  const ForestTuning& tuning = {});

    [[nodiscard]] Cost value() const noexcept { return value_; }
    /// Requires a finite value.
    [[nodiscard]] LinkForest reconstruct() const;

private:
    /// Child subtree (b, qc, jc) added to entry `previous` of kids(q - qc, j - 1 - jc).
    struct KidStep
    {
        Time tau = 0;
        Cost cost = 0;
        int b = -1, qc = 0, jc = 0, previous = -1;
    };

    [[nodiscard]] std::vector<KidStep>& kids(int q, int j) noexcept;
    [[nodiscard]] const std::vector<KidStep>& kids(int q, int j) const noexcept;
    [[nodiscard]] Cost& sub(int a, int q, int j) noexcept;
    [[nodiscard]] Cost sub(int a, int q, int j) const noexcept;
    [[nodiscard]] Cost& root(int q, int j) noexcept;
    [[nodiscard]] Cost root(int q, int j) const noexcept;
    [[nodiscard]] Cost forest(int planes, int j) const noexcept;

    void buildKids(int q, int j, int step, int parentIndex, LinkForest& out) const;
    void buildNode(int q, int j, int label, Time budget, int parentIndex, LinkForest& out) const;

    const ReducedInstance& r_;
    const OnePlaneTable& G_;
    Time T_;
    int Q_, s_;
    std::size_t S_;
    std::vector<std::vector<KidStep>> kids_;
    std::vector<Cost> sub_, root_, forest_;
    Cost value_ = kInfCost;
};

[[nodiscard]] Cost forestCost(const ReducedInstance& r, const OnePlaneTable& G, Time T, int maxTreePlanes, LevelStats* stats = nullptr,
                              const ForestTuning& tuning = {});
} // namespace zeno
