# MO-DaE_YAHSP (descarwin) + ParadisEO, sequential build (no MPI, no OpenMP).
# Run fetch-sources.sh first.
FROM ubuntu:14.04

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential cmake bison flex libgmp-dev libncurses5-dev time \
    && rm -rf /var/lib/apt/lists/* \
    && gcc --version | head -1 && cmake --version | head -1 && bison --version | head -1 && flex --version

ARG DESCARWIN_SHA=cf58125e040b6fe99309554c92c64e2319cfc486
ARG PARADISEO_SHA=84b3601f9027b2fd2241c543db13f0d64ec6380d

COPY src/paradiseo-${PARADISEO_SHA}.tar.gz /tmp/paradiseo.tar.gz
COPY src/descarwin-${DESCARWIN_SHA}.tar.gz /tmp/descarwin.tar.gz
RUN mkdir -p /opt/paradiseo /opt/descarwin \
    && tar xzf /tmp/paradiseo.tar.gz -C /opt/paradiseo --strip-components=1 \
    && tar xzf /tmp/descarwin.tar.gz -C /opt/descarwin --strip-components=1 \
    && rm /tmp/*.tar.gz

# ParadisEO: eo, mo, moeo (static libs in <build>/lib)
ARG JOBS=8
RUN mkdir -p /opt/paradiseo/release /opt/paradiseo/debug \
    && cd /opt/paradiseo/release && cmake .. -DCMAKE_BUILD_TYPE=Release > cmake.log 2>&1 \
    && make -j${JOBS} > make.log 2>&1 || (tail -n 80 make.log; false)
RUN ls -la /opt/paradiseo/release/lib

# Two ParadisEO classes used by dae were never published: shims (HypVol log column only).
COPY patches/moeoUnpublishedShims.h /opt/descarwin/dae/src/utils/moeoUnpublishedShims.h
RUN cd /opt/descarwin \
    && sed -i 's|^#include <moeo>|#include <moeo>\n#include "utils/moeoUnpublishedShims.h"|' dae/src/do/make_checkpoint_dae.h \
    && grep -n "moeoUnpublishedShims" dae/src/do/make_checkpoint_dae.h \
    && cp install-dist.cmake install.cmake && cp dae/install-dist.cmake dae/install.cmake
# Stack buffer overflow in cpt-yahsp option parsing: arg_string holds a letter plus an optional ':'
# per option but is sized nb_options+1, so daemo crashes in getopt without the fix.
ARG PATCH_GETOPT=1
RUN if [ "$PATCH_GETOPT" = "1" ]; then cd /opt/descarwin \
    && sed -i 's|char arg_string\[nb_options + 1\];|char arg_string[nb_options * 2 + 1];|' cpt-yahsp/src/options.cpp \
    && grep -n "char arg_string\[nb_options \* 2 + 1\]" cpt-yahsp/src/options.cpp; fi

# Optional: updateByDeleting calls setup() on an empty sub-population, which reads _pop[0]
# (with asserts on, daemo aborts on "Assertion `_feasible_init' failed"). Guard it.
ARG PATCH_DUALIBEA=0
COPY patches/patch-dualibea.sh /tmp/patch-dualibea.sh
RUN if [ "$PATCH_DUALIBEA" = "1" ]; then sh /tmp/patch-dualibea.sh; fi

# Optional: daemo prints its archive only from FinallyBlock's destructor, so a run out of memory loses it.
# The patch keeps a 64 MiB reserve and, on a failed operator new (exit 101), an early exit() (exit 100) or an
# uncaught exception (exit 102), frees it and prints the archive of the last checkpoint.
ARG PATCH_ARCHIVE_OOM=0
COPY patches/archive-on-oom.patch /tmp/archive-on-oom.patch
RUN if [ "$PATCH_ARCHIVE_OOM" = "1" ]; then cd /opt/descarwin && patch -p1 < /tmp/archive-on-oom.patch; fi

# Serial make: several targets regenerate the same bison/flex parser files, so `make -jN` fails at random.
# Release and Debug (the MO front and plans are only printed #ifndef NDEBUG).
RUN mkdir -p /opt/descarwin/release && cd /opt/descarwin/release \
    && cmake .. -DCMAKE_BUILD_TYPE=Release -DBUILD_DAE_MO=yes \
         -DPARADISEO_DIR=/opt/paradiseo -DPARADISEO_BUILD_DIR=/opt/paradiseo/release > cmake.log 2>&1 \
    && make > make.log 2>&1 || (tail -n 20 cmake.log; grep -n -i -B2 -A12 "error\|No rule" make.log | head -n 150; tail -n 15 make.log; false)
RUN mkdir -p /opt/descarwin/debug && cd /opt/descarwin/debug \
    && cmake .. -DCMAKE_BUILD_TYPE=Debug -DBUILD_DAE_MO=yes \
         -DPARADISEO_DIR=/opt/paradiseo -DPARADISEO_BUILD_DIR=/opt/paradiseo/release > cmake.log 2>&1 \
    && make dae daemo > make.log 2>&1 || (tail -n 20 cmake.log; grep -n -i -B2 -A12 "error\|No rule" make.log | head -n 150; tail -n 15 make.log; false)

# Optimised build that keeps asserts and the NDEBUG-guarded output (stats, final Pareto archive as JSON).
RUN mkdir -p /opt/descarwin/debugO2 && cd /opt/descarwin/debugO2 \
    && cmake .. -DCMAKE_BUILD_TYPE=Debug -DBUILD_DAE_MO=yes \
         "-DCMAKE_C_FLAGS_DEBUG=-O2 -g" "-DCMAKE_CXX_FLAGS_DEBUG=-O2 -g" \
         -DPARADISEO_DIR=/opt/paradiseo -DPARADISEO_BUILD_DIR=/opt/paradiseo/release > cmake.log 2>&1 \
    && make dae daemo > make.log 2>&1 || (tail -n 20 cmake.log; grep -n -i -B2 -A12 "error\|No rule" make.log | head -n 150; tail -n 15 make.log; false)

RUN ls -la /opt/descarwin/debugO2/dae/daemo /opt/descarwin/release/dae/dae /opt/descarwin/release/dae/daemo /opt/descarwin/debug/dae/dae /opt/descarwin/debug/dae/daemo
WORKDIR /work
