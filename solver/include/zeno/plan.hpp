#pragma once

#include <zeno/forest.hpp>
#include <zeno/instance.hpp>
#include <zeno/reduce.hpp>

#include <cstdint>
#include <string>
#include <vector>

namespace zeno
{
/// Locations: 0 is C_I, city i is i + 1, n + 1 is C_G.
struct Leg
{
    int from = 0, to = 0;
    Time depart = 0, arrive = 0;
    int passenger = -1; ///< -1 when empty
    auto operator<=>(const Leg&) const = default;
};

/// A passenger is aboard exactly the legs that name it.
struct Plan
{
    std::vector<std::vector<Leg>> planes;
};

/// Every plane drops off, flies its filler, then picks up. On non-symmetric
/// instances a pick-up may wait, so only checkPlan gives the makespan.
[[nodiscard]] Plan buildPlan(const Instance& instance, const ReducedInstance& r, const LinkForest& forest);

[[nodiscard]] Instance mirrored(const Instance& instance);

/// Time reversal: a plan of mirrored(instance) becomes one of `instance` with
/// the same cost and makespan.
[[nodiscard]] Plan mirrorPlan(const Plan& plan, int n);

struct PlanCheck
{
    bool ok = false;
    std::string error;
    Cost cost = 0;
    Time makespan = 0;
};

/// Shares no code with buildPlan, on purpose.
enum class CentralLegs : std::uint8_t { Reject, Allow };
[[nodiscard]] PlanCheck checkPlan(const Instance& instance, const Plan& plan, CentralLegs central = CentralLegs::Reject);

/// 0-based cities, i < j; both directions last `duration`.
struct CentralEntry
{
    int i = 0, j = 0;
    Time duration = 0;
    auto operator<=>(const CentralEntry&) const = default;
};

/// Central legs must be in `listed`; the instance's central table is not read.
[[nodiscard]] PlanCheck checkPlan(const Instance& instance, const Plan& plan, const std::vector<CentralEntry>& listed);

[[nodiscard]] std::vector<CentralEntry> centralFlightsOf(const Instance& instance, const std::vector<Plan>& plans);

[[nodiscard]] bool fliesCentral(const Plan& plan, int n);
} // namespace zeno
