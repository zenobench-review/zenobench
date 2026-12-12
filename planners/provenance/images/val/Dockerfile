# VAL plan validator, built from source at a pinned commit.
FROM debian:bookworm-slim AS build
RUN apt-get update && apt-get install -y --no-install-recommends \
    git ca-certificates cmake make g++ flex bison && rm -rf /var/lib/apt/lists/*
ARG VAL_COMMIT=master
RUN git clone https://github.com/KCL-Planning/VAL.git /VAL && cd /VAL && git checkout ${VAL_COMMIT} \
 && git rev-parse HEAD > /VAL/COMMIT \
 && cmake -S . -B build -DCMAKE_BUILD_TYPE=Release && cmake --build build -j 8 --target Validate
FROM debian:bookworm-slim
COPY --from=build /VAL/build/bin/ /usr/local/bin/
COPY --from=build /VAL/build/lib* /usr/local/lib/
COPY --from=build /VAL/COMMIT /VAL_COMMIT
ENV LD_LIBRARY_PATH=/usr/local/lib
WORKDIR /work
