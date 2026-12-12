#pragma once

#include <string>
#include <string_view>
#include <vector>

namespace zeno
{
// Run-time switches for ablation. Each optimisation changes the work done,
// never the front. run-configs and thread-configs only add simulated points.
struct Switches
{
    bool forestPrune = true;
    bool forestMerge = true;
    // Off by default: slower wall time in the ablation at equal CPU time.
    bool threadPool = false;
    bool stepFunctions = true;
    bool roleDp = true;
    bool scheduleSearch = true;
    bool gapSearch = true;
    bool tableMerge = true;
    bool priceBound = true;
    // No effect when priceBound is off.
    bool priceProgram = true;
    // No effect when priceBound or priceProgram is off.
    bool priceCentral = true;
    bool onePlane = true;
    bool runConfigs = true;
    bool threadConfigs = true;
};

[[nodiscard]] std::vector<std::string_view> switchNames();

// `list` is comma-separated `name=on|off`; `all` sets every switch.
// Throws std::invalid_argument on an unknown name or value.
void applySwitches(Switches& switches, std::string_view list);

[[nodiscard]] std::string describeSwitches(const Switches& switches);
} // namespace zeno
