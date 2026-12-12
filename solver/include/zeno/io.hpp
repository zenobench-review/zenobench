#pragma once

#include <zeno/instance.hpp>
#include <zeno/legacy_input.hpp>
#include <zeno/metric.hpp>

#include <iosfwd>
#include <optional>
#include <string>
#include <vector>

namespace zeno
{
/// city0 is C_I, city(N+1) is C_G. A `front` is appended as "; makespan cost" comments.
void writePddlProblem(std::ostream& out, const Instance& instance, const Front* front = nullptr);

[[nodiscard]] std::string defaultPddlName(const Instance& instance);

/// The format read by -d.
void writeDataFile(std::ostream& out, const Instance& instance);

namespace cli
{
struct InstanceArguments
{
    legacy::Options options;
    std::optional<metric::Options> metric;
    std::vector<std::string> rest; ///< tokens that are not instance options, in order
};

/// -F is accepted and ignored, for compatibility.
[[nodiscard]] InstanceArguments parseInstanceArguments(const std::vector<std::string>& args);

[[nodiscard]] Instance buildInstance(const InstanceArguments& arguments);

[[nodiscard]] const char* instanceOptionsHelp();

[[nodiscard]] int integerValue(const std::string& flag, const std::string& value);
} // namespace cli
} // namespace zeno
