#pragma once

#include <zeno/flights.hpp>
#include <zeno/instance.hpp>
#include <zeno/plan.hpp>
#include <zeno/solve.hpp>

#include <iosfwd>
#include <optional>
#include <string>
#include <vector>

namespace zeno
{
enum class GapBound
{
    Relaxed,
    Forest,       ///< needs (A1) or (AΔ)
    Roles,        ///< needs A1-NS or T+AL
    Lagrangian,   ///< needs A1-NS or T+AL
    Balanced,     ///< needs A1-NS or T+AL
    Search,       ///< needs A1-NS or T+AL
    Closed,       ///< fastest point only, symmetric
    Work,         ///< fastest point only, needs T or T+AL
    Price,        ///< needs T or T+AL
    PriceCentral, ///< needs T or T+AL and a `central` block
    Split,        ///< gaps only, needs T or T+AL
    Odd,          ///< one plane only, needs H
};

struct Certificate
{
    int version = 1;
    Instance instance;
    std::vector<std::string> assumptions;
    Front front;                          ///< by increasing makespan
    std::vector<Plan> plans;              ///< plans[i] realises front[i]
    std::vector<GapBound> gaps;           ///< gaps[i] for the gap between points i and i + 1
    std::vector<std::vector<Cost>> multipliers;
    GapBound fastest = GapBound::Closed;
    std::vector<PriceProof> gapPrices;
    PriceProof fastestPrice;
    std::vector<SplitProof> gapSplits;    ///< may be shorter than `gaps`
    /// Central flights the plans fly or `price-central` bounds rely on, i < j.
    std::vector<CentralEntry> central;
};

/// Accepted as a synonym of "A1": both (A1) and (AΔ) imply the hub triangles.
inline constexpr const char* kA1OrTriangle = "A1|AD";

/// Hub triangles with aligned durations; alignment is checked, (T) is assumed.
inline constexpr const char* kAlignedRoute = "T+AL";

/// Hub triangles alone. Tokens are compared whole, so this never matches "T+AL".
inline constexpr const char* kHubTriangles = "T";

[[nodiscard]] std::vector<GapBound> symmetricGaps(const Instance& instance, const Front& front);

/// The gap between points i and i + 1 covers the levels T_i .. T_{i+1} - 1.
struct SymmetricGapStats
{
    GapBound kind = GapBound::Relaxed;
    Time level = 0;                    ///< T_{i+1} - 1
    Cost relaxation = 0;               ///< L(level)
    Time levels = 0;                   ///< T_{i+1} - T_i
    Time levelsBelow = 0;              ///< levels T of the gap with L(T) < cost_i
};

/// L is non-increasing in T, so the levels below the front form a suffix, found by bisection.
[[nodiscard]] std::vector<SymmetricGapStats> symmetricGapStats(const Instance& instance, const Front& front, unsigned threads = 0);

/// Throws std::invalid_argument if a `forest` gap is needed and the central flights satisfy neither (A1) nor (AΔ).
[[nodiscard]] Certificate makeCertificate(const Instance& instance, const SolveResult& result);

struct BracketResult;
/// Requires BracketResult::exact() and plans; throws std::invalid_argument otherwise.
[[nodiscard]] Certificate makeBracketCertificate(const Instance& instance, const BracketResult& result);

/// Why an exact bracket cannot be certified, or nothing if it can.
[[nodiscard]] std::optional<std::string> noCertificateReason(const Instance& instance, const BracketResult& result);

void writeCertificate(std::ostream& out, const Certificate& certificate);
/// Throws std::runtime_error with the line number on a syntax error.
[[nodiscard]] Certificate readCertificate(std::istream& in);

struct CertificateCheck
{
    bool ok = false;
    std::vector<std::string> errors;
    std::vector<std::string> relied;
    bool reliedWork = false;
    bool reliedPrice = false;
    std::size_t split = 0;
    std::size_t splitCases = 0;
    std::size_t priceCentral = 0;
    bool reliedOdd = false;
    std::size_t centralFlights = 0;
};

/// Uses the library's dynamic programs, so it checks consistency, not an independent proof.
[[nodiscard]] CertificateCheck checkCertificate(const Certificate& certificate);

/// One `<level> <tree>` per line. Throws std::runtime_error on a malformed line.
[[nodiscard]] std::vector<SplitProof> readSplitProofs(std::istream& input, int n);
} // namespace zeno
