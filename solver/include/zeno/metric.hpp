#pragma once

#include <zeno/instance.hpp>
#include <zeno/legacy_input.hpp>

#include <cstdint>
#include <optional>
#include <string>
#include <utility>
#include <vector>

/// Cities are points and every flight lasts the distance between its ends.
namespace zeno::metric
{
enum class Geometry : std::uint8_t
{
    Plane,  ///< Euclidean distances
    Sphere, ///< great-circle distances on a sphere of radius kEarthRadius
};

enum class Hubs : std::uint8_t
{
    Same,  ///< C_I and C_G are one point, so d = dbar: (S) holds exactly
    Apart, ///< two points: the instance is non-symmetric
};

/// (x, y) in the plane, or (latitude, longitude) in degrees.
struct Point
{
    double x = 0, y = 0;
};

/// km
inline constexpr double kEarthRadius = 6371.0;
inline constexpr double kSquareSide = 100.0;

struct Options
{
    Geometry geometry = Geometry::Plane;
    Hubs hubs = Hubs::Same;
    std::uint64_t seed = 1;
    std::optional<std::string> coordsFile;            ///< read the points instead of drawing them
    std::optional<std::pair<Cost, Cost>> randomCosts; ///< uniform integer costs in [lo, hi]; else -C
};

/// hubs is {C_I} under Hubs::Same, {C_I, C_G} under Hubs::Apart.
struct Layout
{
    std::vector<Point> hubs;
    std::vector<Point> cities;
};

[[nodiscard]] double distance(Geometry geometry, const Point& a, const Point& b);

/// C_G is drawn last, so a seed gives the same cities under both Hubs. No
/// standard distributions: a seed gives the same points on every platform.
[[nodiscard]] Layout randomLayout(Geometry geometry, Hubs hubs, int n, std::uint64_t seed);

/// One point per line, optionally after a label: "CDG,49.0097,2.5479".
[[nodiscard]] Layout readLayout(const std::string& path, Geometry geometry, Hubs hubs);

struct Durations
{
    std::vector<Time> d, dbar;
    FlightTable central;
};

/// Rounding can break the triangle inequality, so the rounded durations are
/// replaced by shortest paths.
[[nodiscard]] Durations roundedDurations(const Layout& layout, Geometry geometry, double scale);

/// Generated costs are not scaled by -r.
[[nodiscard]] Instance buildInstance(const legacy::Options& base, const Options& metric);
} // namespace zeno::metric
