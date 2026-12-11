# Japandi wallpapers in the HinokiMoss palette (profiles/home/noctalia-palettes.nix),
# each as a <name>-dark / <name>-light pair: enzan (misty ridges under a pale
# sun), enso (brushed circle on washi) and sansui (raked gravel, two stones).
# The SVGs are the sources; this renders them to 1920x1080 PNGs.
{
  lib,
  runCommand,
  resvg,
}:
runCommand "hinokimoss-wallpapers" {
  nativeBuildInputs = [resvg];
  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.fileFilter (f: f.hasExt "svg") ./.;
  };
} ''
  mkdir -p $out
  for f in $src/*.svg; do
    resvg "$f" "$out/$(basename "$f" .svg).png"
  done
''
