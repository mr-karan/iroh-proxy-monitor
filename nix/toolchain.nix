# Clang and the desktop headers in one folder, laid out like /usr.
# Blood lets a downloaded package read headers only from there: bin/clang's own
# prefix. It also clears CPATH and the like, so every path is in the command.
{
  lib,
  stdenv,
  runCommand,
  llvmPackages,
  dbus,
  fontconfig,
  freetype,
  harfbuzz,
  libxcb,
  libxkbcommon,
  wayland,
  wgpu-native,
  xorgproto,
}:
let
  libraries = [
    dbus
    fontconfig
    freetype
    harfbuzz
    libxcb
    libxkbcommon
    wayland
    wgpu-native
  ];
  gcc = stdenv.cc.cc;
  libc = stdenv.cc.libc;
  libDirs = map (p: "${lib.getLib p}/lib") (
    libraries
    ++ [
      libc
      gcc
    ]
  );
  major = lib.versions.major llvmPackages.clang-unwrapped.version;

  compileFlags = [
    "-resource-dir=@out@/lib/clang/${major}"
    "-nostdlibinc"
    "-idirafter @out@/include"
    "-idirafter @out@/include/freetype2"
    "-idirafter @out@/include/harfbuzz"
    "-idirafter @out@/include/dbus-1.0"
    "-DUI_LINUX_HAS_WGPU=1"
    "-Wno-unused-command-line-argument"
  ];
  linkFlags = [
    "--gcc-install-dir=${gcc}/lib/gcc/${stdenv.hostPlatform.config}/${gcc.version}"
    "-B${libc}/lib"
    "-Wl,-dynamic-linker,${stdenv.cc.bintools.dynamicLinker}"
  ]
  ++ map (d: "-L${d} -Wl,-rpath,${d}") libDirs;
in
runCommand "blood-toolchain-${llvmPackages.clang-unwrapped.version}"
  {
    passthru = { inherit libDirs; };
  }
  ''
    mkdir -p $out/bin $out/include $out/lib/clang
    for dev in ${lib.concatMapStringsSep " " (p: "${lib.getDev p}") ([ libc xorgproto ] ++ libraries)}; do
      cp -rL --no-preserve=mode $dev/include/. $out/include/
    done
    cp --no-preserve=mode ${lib.getLib dbus}/lib/dbus-1.0/include/dbus/*.h $out/include/dbus-1.0/dbus/
    cp -rL --no-preserve=mode ${lib.getLib llvmPackages.clang-unwrapped}/lib/clang/${major} $out/lib/clang/
    chmod -R u+w $out/lib/clang
    cp -rL --no-preserve=mode ${llvmPackages.compiler-rt}/lib $out/lib/clang/${major}/ || true

    ln -s ${llvmPackages.lld}/bin/ld.lld $out/bin/ld.lld
    for tool in llvm-ar llvm-ranlib llvm-nm llvm-objcopy llvm-strip; do
      ln -s ${llvmPackages.llvm}/bin/$tool $out/bin/$tool
    done

    cat > $out/bin/clang <<'SCRIPT'
    #!${stdenv.shell}
    compile=(${lib.concatStringsSep " " compileFlags})
    link=(${lib.concatStringsSep " " linkFlags})
    # A bare `clang -v` asks for the version; linker flags would make it link.
    [[ $# -le 2 && $1 == -v ]] && link=()
    exec ${llvmPackages.clang-unwrapped}/bin/clang "''${compile[@]}" "''${link[@]}" "$@"
    SCRIPT
    substituteInPlace $out/bin/clang --replace-fail '@out@' "$out"
    chmod +x $out/bin/clang
  ''
