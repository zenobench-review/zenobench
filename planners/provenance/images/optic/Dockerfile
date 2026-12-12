# OPTIC (Benton, Coles, Coles 2012), built from source with CLP.
# Recipe of the repository's own Singularity file.
FROM ubuntu:focal
ENV DEBIAN_FRONTEND=noninteractive TZ=Etc/UTC LC_ALL=C
RUN apt-get update && apt-get install --no-install-recommends -y \
      build-essential cmake g++ make perl bison flex ca-certificates git \
      coinor-libcbc-dev coinor-libclp-dev coinor-libcgl-dev coinor-libcoinutils-dev \
      libgsl-dev libfl-dev libbison-dev zlib1g-dev libbz2-dev time \
    && rm -rf /var/lib/apt/lists/*
ARG OPTIC_COMMIT=770a60c4e0c0914924326329bd250722d1342d3e
RUN git clone https://github.com/roveri-marco/optic.git /planner \
    && cd /planner && git checkout ${OPTIC_COMMIT} \
    && ./run-cmake-release && ./build-release \
    && cp /planner/release/optic/optic-clp /usr/local/bin/optic-clp
WORKDIR /work
ENTRYPOINT []
