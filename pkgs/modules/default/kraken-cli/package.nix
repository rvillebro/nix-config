{
  lib,
  rustPlatform,
  fetchFromGitHub,
  aws-lc,
  cacert,
  pkg-config,
  python3,
  versionCheckHook,
}:
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "kraken-cli";
  version = "0.6.0";

  src = fetchFromGitHub {
    owner = "krakenfx";
    repo = "kraken-cli";
    tag = "v${finalAttrs.version}";
    hash = "sha256-eo749yIh4usQVBUxtfVVt+/c0PxjEKro4x8GpuAPf6Q=";
  };

  cargoHash = "sha256-+pnZoopt+y6Ly+jYw+NwuTbAmiVEOyWom4teOWiPUq8=";

  # Builds all three front-ends: kraken, kraken-mcp and kraken-shell.
  cargoBuildFlags = ["--package=kraken-cli"];
  cargoTestFlags = finalAttrs.cargoBuildFlags;
  # Upstream's released binaries carry this (`record --to duckdb`). It compiles
  # the DuckDB vendored in the crate, which makes up most of the build time.
  buildFeatures = ["record-duckdb"];

  nativeBuildInputs = [pkg-config];
  # nixpkgs makes aws-lc-sys link the system library instead of its vendored copy.
  buildInputs = [aws-lc];

  # The plugin tests run generated Python scripts.
  nativeCheckInputs = [python3];
  # The HTTP client refuses to start without CA certificates, even in offline tests.
  # buildRustPackage sets an empty RUST_LOG, which hides warnings the tests expect.
  preCheck = ''
    export SSL_CERT_FILE=${cacert}/etc/ssl/certs/ca-bundle.crt
    unset RUST_LOG
  '';

  nativeInstallCheckInputs = [versionCheckHook];
  versionCheckProgram = "${placeholder "out"}/bin/kraken";
  doInstallCheck = true;

  meta = {
    description = "Trade, query and manage a Kraken account from the terminal";
    homepage = "https://github.com/krakenfx/kraken-cli";
    changelog = "https://github.com/krakenfx/kraken-cli/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.mit;
    mainProgram = "kraken";
    platforms = lib.platforms.linux;
  };
})
