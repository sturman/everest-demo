FROM ghcr.io/everest/everest-ci/build-kit-base:v1.6.0

ARG EVEREST_VERSION=2026.10.0
ENV EVEREST_VERSION=${EVEREST_VERSION}

RUN echo "Copying compile-time patches before starting compile"

COPY . /tmp/

RUN echo "Installing patch and vim"
RUN bash /tmp/os-pkg-install.sh

# The following mirrors EVerest's .ci/build-kit/docker/Dockerfile for 2026.10.0,
# which upstream CI layers on top of build-kit-base

# The EEBUS module builds eebus-grpc with Go. everest-ci v1.6.0 (run-env-base) always installs
# the linux-amd64 Go tarball, so on arm64 `go` fails with "Exec format error". Reinstall the
# same Go version for the target architecture.
ARG TARGETARCH
RUN if [ "${TARGETARCH}" != "amd64" ]; then \
        rm -rf /usr/local/go \
        && curl -fsSL "https://go.dev/dl/go${GO_VERSION}.linux-${TARGETARCH}.tar.gz" \
           | tar -C /usr/local -xz; \
    fi \
 && go version

# EVerest 2026.10 needs edm >= 0.9.0; build-kit-base v1.6.0 ships 0.8.0, which fails
# configure. Without edm in PATH the build installs its own.
RUN python3 -m pip uninstall -y --break-system-packages edm_tool

# compile.sh builds with -DEVEREST_ENABLE_RS_SUPPORT=ON, which needs Rust >= 1.86 and cxxbridge
ARG RUST_VERSION=1.86.0
ARG CXXBRIDGE_VERSION=1.0.194
ENV RUSTUP_HOME=/usr/local/rustup \
    CARGO_HOME=/usr/local/cargo \
    PATH=/usr/local/cargo/bin:$PATH
RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs \
      | sh -s -- -y --no-modify-path --profile minimal \
           --component rustfmt --default-toolchain ${RUST_VERSION} \
 && cargo install cxxbridge-cmd --locked --version ${CXXBRIDGE_VERSION} \
 && rm -rf ${CARGO_HOME}/registry ${CARGO_HOME}/git \
 && chmod -R a+w ${CARGO_HOME} ${RUSTUP_HOME}

# Cloning the repo now and copying files over
RUN echo "Clone and initial compile"
RUN bash /tmp/initial-install.sh
RUN /entrypoint.sh run-script compile \
    && /entrypoint.sh run-script install

# The previous approach works for code patches to the
# modules in everest-core, which are checked out as part
# of the build. However, it does not work for patches to the
# libraries that the modules use because the modules are
# downloaded as part of the build

# so we need to apply them post-build and then recompile and
# re-install. If there was a way to split the prep and the
# build (e.g. between the cmake and the ninja, we could apply
# it there. But this is what we have to work with :(

RUN echo "Applying library patches"
RUN bash /tmp/demo-patch-scripts/apply-library-patches.sh
RUN /entrypoint.sh run-script compile \
   && /entrypoint.sh run-script install

# cleanup
RUN apt-get -y remove --purge build-essential
RUN apt-get clean && rm -rf /var/lib/apt/lists/* /var/tmp/*

# Copy over the non-compiled patches *after* compilation and installation
RUN echo "Applying Post-Build patches..."
RUN bash /tmp/demo-patch-scripts/apply-runtime-patches.sh

COPY run-test.sh /ext/source/tests/run-test.sh
COPY run-ocpp-tests.sh /ext/source/tests/run-ocpp-tests.sh

LABEL org.opencontainers.image.source=https://github.com/everest/everest-demo
