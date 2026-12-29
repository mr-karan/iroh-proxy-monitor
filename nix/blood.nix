# The Blood compiler, from the project's own release archive.
# Keep `version` equal to `toolchain` in package.blood.
{
  lib,
  stdenv,
  fetchurl,
  patchelf,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "blood";
  version = "0.0.26";

  src = fetchurl {
    url = "https://github.com/anomalyco/blood/releases/download/v${finalAttrs.version}/blood-${finalAttrs.version}-linux-x86_64.tar.gz";
    hash = "sha256-SNhVlUCDERKuNdVpnbmQ7sUXZWbu6OOsKVBf005iweY=";
  };
  sourceRoot = ".";

  nativeBuildInputs = [ patchelf ];
  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;
  dontPatchELF = true;

  # Blood checks std-store by content hash, so only the two programs are patched.
  installPhase = ''
    runHook preInstall
    mkdir -p $out/libexec/blood $out/bin
    cp -r blood blood-dev std-store $out/libexec/blood/
    for program in blood blood-dev; do
      if [ ! -L $out/libexec/blood/$program ]; then
        patchelf --set-interpreter ${stdenv.cc.bintools.dynamicLinker} $out/libexec/blood/$program
      fi
    done
    ln -s $out/libexec/blood/blood $out/bin/blood
    runHook postInstall
  '';

  meta = {
    description = "Compiler for the Blood programming language";
    homepage = "https://blood-lang.org";
    license = lib.licenses.mit;
    mainProgram = "blood";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
