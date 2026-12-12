#pragma once

#include <zeno/forest.hpp>
#include <zeno/one_plane.hpp>
#include <zeno/reduce.hpp>
#include <zeno/types.hpp>

#include <utility>
#include <vector>

namespace zeno
{
/// v[k] on [x[k], x[k + 1]), +infinity before x[0]. Values need not be monotone.
class StepFunction
{
public:
    [[nodiscard]] Cost operator()(Time T) const noexcept;
    [[nodiscard]] std::size_t size() const noexcept { return x_.size(); }
    [[nodiscard]] bool empty() const noexcept { return x_.empty(); }
    [[nodiscard]] const std::vector<Time>& steps() const noexcept { return x_; }
    [[nodiscard]] const std::vector<Cost>& values() const noexcept { return v_; }

    [[nodiscard]] static StepFunction constant(Cost c);
    /// Points sorted by increasing load.
    [[nodiscard]] static StepFunction staircase(const std::vector<std::pair<Time, Cost>>& points);

    /// An unchanged value, or a leading +infinity, adds nothing.
    void push(Time at, Cost value);
    void clear() noexcept;

private:
    std::vector<Time> x_;
    std::vector<Cost> v_;
};

/// out = min(out, a(T) + b(T - shift) + add) for from <= T <= limit.
void accumulateMin(StepFunction& out, const StepFunction& a, const StepFunction& b, Time shift, Cost add, Time from, Time limit,
                   StepFunction& scratch);

/// relaxedCost on every level of [lo, hi] in one pass; meaningful on [lo, hi] only.
/// Pruning by `bound`, an upper bound at every level, keeps the result exact.
[[nodiscard]] StepFunction relaxedFunction(const ReducedInstance& r, const OnePlaneTable& G, Time lo, Time hi, unsigned threads = 1,
                                           LevelStats* stats = nullptr, const StepFunction* bound = nullptr);

/// forestCost on every level of [lo, hi] in one pass.
[[nodiscard]] StepFunction forestFunction(const ReducedInstance& r, const OnePlaneTable& G, Time lo, Time hi, int maxTreePlanes,
                                          unsigned threads = 1, LevelStats* stats = nullptr);
} // namespace zeno
