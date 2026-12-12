#pragma once

#include <zeno/types.hpp>

#include <span>
#include <utility>
#include <vector>

namespace zeno
{
/// G[m][T]: minimum cost of m landings whose durations sum to at most T.
/// The staircase layout stores only the Pareto points, so its size does not
/// depend on the magnitude of the durations.
class OnePlaneTable
{
public:
    enum class Layout
    {
        Automatic, ///< dense unless it would exceed kDenseCells cells
        Dense,
        Staircase,
    };
    static constexpr std::size_t kDenseCells = std::size_t{1} << 22;

    /// `merge` builds staircase rows by pairwise merges instead of a sort; same table.
    OnePlaneTable(std::span<const Time> d, std::span<const Cost> c, int maxLandings, Time maxLevel, Layout layout = Layout::Automatic,
                  bool merge = false);

    /// G[m][T]; infinity for T < 0. Requires 0 <= m <= maxLandings() and T <= maxLevel().
    [[nodiscard]] Cost operator()(int m, Time level) const noexcept
    {
        if(level < 0)
            return kInfCost;
        if(dense_)
            return table_[static_cast<std::size_t>(m) * width_ + static_cast<std::size_t>(level)];
        return stairLookup(m, level);
    }

    [[nodiscard]] int maxLandings() const noexcept { return maxLandings_; }
    [[nodiscard]] Time maxLevel() const noexcept { return maxLevel_; }
    [[nodiscard]] bool dense() const noexcept { return dense_; }
    /// Cells, or staircase points.
    [[nodiscard]] std::size_t size() const noexcept;

    [[nodiscard]] std::vector<std::pair<Time, Cost>> paretoPoints(int m, Time maxLevel) const;

    /// Requires a finite value.
    [[nodiscard]] std::vector<int> witness(int m, Time level) const;

private:
    struct Stair
    {
        Time load = 0;
        Cost cost = 0;
        int city = -1;     ///< last city added
        int previous = -1; ///< index in the staircase of m - 1
    };

    [[nodiscard]] Cost stairLookup(int m, Time level) const noexcept;
    [[nodiscard]] int stairIndex(int m, Time level) const noexcept;
    void buildDense();
    void buildStaircase(bool merge);

    std::vector<Time> d_;
    std::vector<Cost> c_;
    int maxLandings_;
    Time maxLevel_;
    bool dense_;
    std::size_t width_;
    std::vector<Cost> table_;
    std::vector<std::vector<Stair>> stairs_;
};
} // namespace zeno
