#pragma once

#include <zeno/instance.hpp>

#include <optional>
#include <string>
#include <vector>

namespace zeno::legacy
{
/// Instance options of the 2016 solvers. Unlike them, zeno never swaps the
/// duration and cost vectors: a 2016 "-C a -D b" is "-C b -D a" here.
struct Options
{
    int n = 3, t = 3, p = 2;
    std::optional<std::string> dataFile;
    int costFunction = 3;                ///< -C: 1 log, 2 sqrt, 3 identity, 4 2^i, 5 5(i/2) + 0.1(i%2)
    int durationFunction = 3;            ///< -D
    std::optional<int> eastFunction;     ///< -E (non-symmetric when -E and -W are both set)
    std::optional<int> westFunction;     ///< -W
    double adjust = 1;                   ///< -r
    double scaleC = 1, transC = 0;       ///< -j, -k: c_i = x f(j i + k) + y
    double scaleD = 1, transD = 0;       ///< -l, -m: d_i = x g(l (n + 1 - i) + m) + y
    double x = 1, y = 0;                 ///< -x, -y
};

[[nodiscard]] Instance buildInstance(const Options& options);

[[nodiscard]] std::vector<Cost> generatedCosts(const Options& options, double adjust);
} // namespace zeno::legacy
