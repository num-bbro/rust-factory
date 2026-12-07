# Release image for the service. Build: `just image`; test: `just acceptance`. Base images are pinned by digest;
# Dependabot proposes updates. See docs/adr/0005-release-image-and-acceptance.md.

# --- build stage: compile with the same Rust version as rust-toolchain.toml -----------------
FROM docker.io/library/rust:1.100-slim-trixie@sha256:391b75c3f92c9be38199a8c5b93a4e05394f1b33e288aac99f327706f918a578 AS build
WORKDIR /src
COPY . .
# The image already contains Rust 1.100; drop the toolchain file so rustup does not download the
# extra components (rustfmt, clippy, llvm-tools) it lists for development.
RUN rm -f rust-toolchain.toml
RUN --mount=type=cache,target=/usr/local/cargo/registry \
    --mount=type=cache,target=/src/target \
    cargo build --release --locked -p app && cp target/release/app /app

# --- runtime stage: no shell, no package manager, non-root (uid 65532) -----------------------
FROM gcr.io/distroless/cc-debian13:nonroot@sha256:46bae1955087b0be4992274c775bbc94896c664fad4a45c0ab0cbbb6d4cf47ea
ARG VERSION=dev
LABEL org.opencontainers.image.source="https://github.com/num-bbro/rust-factory" \
      org.opencontainers.image.description="Rust software factory example service" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.version="${VERSION}"
COPY --from=build /app /app
ENV PORT=8080
EXPOSE 8080
HEALTHCHECK --interval=10s --timeout=3s --start-period=5s --retries=3 CMD ["/app", "healthcheck"]
ENTRYPOINT ["/app"]
