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

# FUSE clients for the competitor profile (conf/competitor.config), pinned so a
# client upgrade never shows up as a Fusion delta. Unused by the Fusion profile.
ARG MOUNTPOINT_VERSION=1.24.0
ARG BLOBFUSE2_VERSION=2.5.5
ARG GCSFUSE_VERSION=3.12.1
ARG TARGETARCH=amd64

RUN apt-get update \
 && apt-get install -y --no-install-recommends wget fuse3 s3fs \
 && mparch="$([ "${TARGETARCH}" = arm64 ] && echo arm64 || echo x86_64)" \
 && wget -q "https://s3.amazonaws.com/mountpoint-s3-release/${MOUNTPOINT_VERSION}/${mparch}/mount-s3-${MOUNTPOINT_VERSION}-${mparch}.deb" -O /tmp/mount-s3.deb \
 && wget -q "https://packages.microsoft.com/ubuntu/24.04/prod/pool/main/b/blobfuse2/blobfuse2_${BLOBFUSE2_VERSION}_${TARGETARCH}.deb" -O /tmp/blobfuse2.deb \
 && wget -q "https://github.com/GoogleCloudPlatform/gcsfuse/releases/download/v${GCSFUSE_VERSION}/gcsfuse_${GCSFUSE_VERSION}_${TARGETARCH}.deb" -O /tmp/gcsfuse.deb \
 && apt-get install -y --no-install-recommends /tmp/mount-s3.deb /tmp/blobfuse2.deb /tmp/gcsfuse.deb \
 && rm -rf /tmp/*.deb /var/lib/apt/lists/* \
 && mount-s3 --version \
 && blobfuse2 --version \
 && gcsfuse --version \
 && command -v s3fs

WORKDIR /benchmarks
