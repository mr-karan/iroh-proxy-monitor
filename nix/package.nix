# The app. Blood fetches its own packages, so they come in as one pinned download.
{
  lib,
  stdenvNoCC,
  blood,
  toolchain,
  cacert,
  git,
  makeWrapper,
  systemd,
  vulkan-loader,
}:
let
  version = "0.1.0";

  # Changes when package.lock changes: set `outputHash` to lib.fakeHash, build, and copy the new one.
  bloodPackages = stdenvNoCC.mkDerivation {
    name = "iroh-proxy-monitor-blood-packages";
    src = lib.fileset.toSource {
      root = ../.;
      fileset = lib.fileset.unions [
        ../package.blood
        ../package.lock
      ];
    };
    nativeBuildInputs = [
      blood
      git
    ];
    buildPhase = ''
      export HOME=$TMPDIR BLOOD_PKG_CACHE=$TMPDIR/packages
      # Blood clears the environment before it runs git, so the certificates go in git's own settings.
      git config --global http.sslCAInfo ${cacert}/etc/ssl/certs/ca-bundle.crt
      mkdir src
      blood pkg fetch
      rm -rf $BLOOD_PKG_CACHE/git
    '';
    installPhase = "cp -r $BLOOD_PKG_CACHE $out";
    dontFixup = true;
    outputHashMode = "recursive";
    outputHash = "sha256-E0HeVnQQZlKOpQksgGM9YWaTv5Gs10sToW4XBE8w3cg=";
  };
in
stdenvNoCC.mkDerivation {
  pname = "iroh-proxy-monitor";
  inherit version;

  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ../data
      ../package.blood
      ../package.lock
      ../src
    ];
  };

  nativeBuildInputs = [
    blood
    makeWrapper
    toolchain
  ];

  env = {
    BLOOD_CC = "${toolchain}/bin/clang";
    BLOOD_OFFLINE = "1";
  };

  buildPhase = ''
    runHook preBuild
    export HOME=$TMPDIR BLOOD_PKG_CACHE=$TMPDIR/packages
    cp -r --no-preserve=mode ${bloodPackages} $BLOOD_PKG_CACHE
    blood build -o iroh-proxy-monitor
    runHook postBuild
  '';

  doCheck = true;
  checkPhase = ''
    runHook preCheck
    blood test
    runHook postCheck
  '';

  # The system's own systemctl and journalctl win when they are on PATH. wgpu loads the Vulkan loader by name.
  installPhase = ''
    runHook preInstall
    install -Dm755 iroh-proxy-monitor -t $out/bin
    install -Dm644 data/iroh-proxy-monitor.desktop -t $out/share/applications
    install -Dm644 data/iroh-proxy-monitor.svg -t $out/share/icons/hicolor/scalable/apps
    wrapProgram $out/bin/iroh-proxy-monitor \
      --suffix PATH : ${lib.makeBinPath [ systemd ]} \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ vulkan-loader ]}
    runHook postInstall
  '';

  dontPatchELF = true;

  meta = {
    description = "Shows whether iroh-proxy is direct, on the relay or down";
    license = lib.licenses.mit;
    mainProgram = "iroh-proxy-monitor";
    platforms = [ "x86_64-linux" ];
  };
}
