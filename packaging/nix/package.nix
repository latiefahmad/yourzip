{
  lib,
  stdenv,
  rustPlatform,
  fetchFromGitHub,
  installShellFiles,
  versionCheckHook,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "yourzip";
  version = "1.0.0";

  src = fetchFromGitHub {
    owner = "latiefahmad";
    repo = "yourzip";
    tag = "yourzip-v.${finalAttrs.version}";
    hash = lib.fakeHash;
  };

  cargoHash = lib.fakeHash;

  buildAndTestSubdir = "crates/cli";

  # The tests lower limits through environment variables that only debug
  # builds read.
  checkType = "debug";

  nativeBuildInputs = [ installShellFiles ];

  # The other installers also put the short name `yz` on PATH.
  postInstall = ''
    ln -s yourzip $out/bin/yz
  ''
  + lib.optionalString (stdenv.buildPlatform.canExecute stdenv.hostPlatform) ''
    installShellCompletion --cmd yourzip \
      --bash <($out/bin/yourzip completions bash) \
      --fish <($out/bin/yourzip completions fish) \
      --zsh <($out/bin/yourzip completions zsh)
    $out/bin/yourzip man > yourzip.1
    installManPage yourzip.1
  '';

  nativeInstallCheckInputs = [ versionCheckHook ];
  doInstallCheck = true;

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Extract huge archives in place, needing free space only for the contents";
    homepage = "https://yourzip.dev";
    changelog = "https://github.com/latiefahmad/yourzip/releases/tag/yourzip-v.${finalAttrs.version}";
    license =
      with lib.licenses;
      OR [
        mit
        asl20
      ];
    maintainers = [ ];
    mainProgram = "yourzip";
  };
})
