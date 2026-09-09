FROM ubuntu:24.04

# mdtest ships in the IOR suite, which has no Ubuntu package, so build it from
# source against the system MPI. Pinned to a specific hpc/ior commit for
# reproducible numbers. We track master rather than the 4.0.0 release because the
# rename-phase flag (-U) landed after 4.0.0. openmpi-bin provides mpirun for
# multi-rank runs. `command -v mdtest` fails the build if the install ever stops
# producing it.
ARG IOR_REF=5fcf0ba995fd

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      build-essential autoconf automake libtool pkg-config autoconf-archive \
      git ca-certificates libopenmpi-dev openmpi-bin bash \
 && git clone https://github.com/hpc/ior /tmp/ior \
 && cd /tmp/ior \
 && git checkout "${IOR_REF}" \
 && ./bootstrap \
 && ./configure \
 && make -j"$(nproc)" \
 && make install \
 && cd / && rm -rf /tmp/ior \
 && rm -rf /var/lib/apt/lists/* \
 && command -v mdtest

WORKDIR /benchmarks
