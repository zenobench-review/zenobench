#pragma once

#include <zeno/instance.hpp>
#include <zeno/one_plane.hpp>
#include <zeno/plan.hpp>
#include <zeno/reduce.hpp>
#include <zeno/roles.hpp>

#include <chrono>
#include <cstddef>
#include <optional>
#include <utility>
#include <vector>

namespace zeno
{
/// Per plane: drop-offs in order, crossings, pick-ups in order.
struct TemplateSchedule
{
    std::vector<std::vector<int>> drops, picks, crossings; ///< reduced city indices
    /// match[k][l]: the drop-off (plane, position) whose passenger pick-up l of plane k collects.
    std::vector<std::vector<std::pair<std::size_t, std::size_t>>> match;
};

/// In original time units.
[[nodiscard]] Time templateMakespan(const Instance& instance, const ReducedInstance& r, const TemplateSchedule& schedule);
[[nodiscard]] Plan templatePlan(const Instance& instance, const ReducedInstance& r, const TemplateSchedule& schedule);

using Deadline = std::chrono::steady_clock::time_point;

struct ExactSchedule
{
    bool complete = true;                   ///< false when the budget ran out
    std::optional<TemplateSchedule> best;   ///< a schedule with makespan < below, if one exists
    Time makespan = 0;
};

/// Looks for a schedule of the configuration with makespan < `below`. When
/// `complete`, finding none proves the least makespan is >= below.
[[nodiscard]] ExactSchedule exactSchedule(const Instance& instance, const ReducedInstance& r, const RoleConfig& config, Time below,
                                          std::size_t budget = 2'000'000, Deadline deadline = Deadline::max(), bool fast = false);

struct GapSearch
{
    enum class Outcome
    {
        Closed,     ///< no role configuration of cost < costBelow has a schedule finishing before makespanBelow
        Found,      ///< `found` is such a configuration's plan
        Incomplete, ///< the budget ran out
    };
    Outcome outcome = Outcome::Incomplete;
    std::optional<std::pair<FrontPoint, Plan>> found;
    std::size_t configurations = 0;
};

/// Searches every role configuration of cost < costBelow that fits level T.
/// Closed is a proof under (A1-NS), or under (T) with aligned durations.
[[nodiscard]] GapSearch searchGap(const Instance& instance, const ReducedInstance& r, const OnePlaneTable& fill, const RoleRelaxation& roles,
                                  Time T, Cost costBelow, Time makespanBelow, std::size_t budget = 20'000'000,
                                  Deadline deadline = Deadline::max(), bool fast = false, bool fastSchedule = false);
} // namespace zeno
