// Shim written in 2026 for the MO-DaE_YAHSP build spike. NOT original code.
//
// descarwin (commit cf58125, dae/src/do/make_checkpoint_dae.h) uses two classes
// that exist in no public ParadisEO branch: moeoDualHyperVolumeMetric and
// moeoUnaryMetricStat. They are only used for the "HypVol" column of the
// per-generation log (a monitoring statistic), not by the search itself
// (IBEA uses moeoHypervolumeBinaryMetric + moeoExpBinaryIndicatorBasedDualFitnessAssignment,
// both present in ParadisEO).
//
// The two classes below are reconstructed from their call site and from
// moeoDualHyperVolumeDifferenceMetric / moeoBinaryMetricStat.
#ifndef MOEO_UNPUBLISHED_SHIMS_H_
#define MOEO_UNPUBLISHED_SHIMS_H_

#include <vector>
#include <string>
#include <moeo>

// Unary hypervolume of a (feasibility-homogeneous) set of dual objective
// vectors, against a fixed reference point, without normalisation.
template<class ObjectiveVector>
class moeoDualHyperVolumeMetric : public moeoVectorUnaryMetric<ObjectiveVector, double>
{
public:
    moeoDualHyperVolumeMetric( bool /*normalize*/, ObjectiveVector& ref_point )
        : _ref_point(ref_point), _bounds(ObjectiveVector::Traits::nObjectives(), eoRealInterval(0,1))
    {}

    double operator()( const std::vector<ObjectiveVector>& set )
    {
        if( set.size() == 0 ) { return 0.0; }
        // same call as at the end of moeoDualHyperVolumeDifferenceMetric::operator()
        moeoHyperVolumeMetric<ObjectiveVector> unary( _ref_point, _bounds );
        return unary( set );
    }

protected:
    ObjectiveVector _ref_point;
    std::vector<eoRealInterval> _bounds;
};

// Wraps a unary metric on the objective vectors of the population as an eoStat.
template<class MOEOT, class T = double>
class moeoUnaryMetricStat : public eoStat<MOEOT, T>
{
public:
    typedef typename MOEOT::ObjectiveVector ObjectiveVector;

    moeoUnaryMetricStat( moeoVectorUnaryMetric<ObjectiveVector, T>& metric,
                         std::string description, T default_value = 0 )
        : eoStat<MOEOT,T>( default_value, description ), _metric(metric)
    {}

    virtual std::string className(void) const { return "moeoUnaryMetricStat"; }

    virtual void operator()( const eoPop<MOEOT>& pop )
    {
        if( pop.size() ) {
            std::vector<ObjectiveVector> front;
            for( unsigned int i=0; i<pop.size(); i++ ) {
                front.push_back( pop[i].objectiveVector() );
            }
            this->value() = _metric( front );
        }
    }

protected:
    moeoVectorUnaryMetric<ObjectiveVector, T>& _metric;
};

#endif // MOEO_UNPUBLISHED_SHIMS_H_
