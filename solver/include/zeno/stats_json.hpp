#pragma once

#include <zeno/instance.hpp>
#include <zeno/ns.hpp>
#include <zeno/solve.hpp>

#include <iosfwd>
#include <string>

namespace zeno
{
/// Bumped when a field changes meaning or disappears, not when one is added.
inline constexpr int kStatsJsonVersion = 1;

struct BuildInfo
{
    std::string commit; ///< empty when unknown (then left out)
    bool dirty = false;
};

void writeStatsJson(std::ostream& out, const Instance& instance, const SolveResult& result, const BuildInfo& build = {}, unsigned threads = 0);

void writeStatsJson(std::ostream& out, const Instance& instance, const BracketResult& result, const BuildInfo& build = {});
} // namespace zeno
