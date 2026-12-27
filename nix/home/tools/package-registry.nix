# Packages from every registry Takumi Guard supports (npm, PyPI, RubyGems, Go modules, Packagist, crates.io) come
# through it, a proxy that refuses known malicious packages. Repositories pin the proxy for their own work; this covers
# everything else on the machine.
{ lib, pkgs, ... }:
let
  npm = "https://npm.flatt.tech/";
  pypi = "https://pypi.flatt.tech/simple/";
  rubygems = "https://rubygems.flatt.tech/";
  composer = "${pkgs.php84Packages.composer}/bin/composer";
in
{
  # Environment variables rather than ~/.npmrc and pip.conf, which also hold credentials that do not belong here.
  home.sessionVariables = {
    # Upper case, because mise's own npm client reads only NPM_CONFIG_*. bun reads it too.
    NPM_CONFIG_REGISTRY = npm;
    YARN_REGISTRY = npm;
    YARN_NPM_REGISTRY_SERVER = npm;
    PIP_INDEX_URL = pypi;
    UV_DEFAULT_INDEX = pypi;
    # No ",direct" fallback, which would let a refused module be fetched from its source instead.
    GOPROXY = "https://golang.flatt.tech";
    # The anonymous tier needs a token to be sent, and this placeholder is the documented one.
    CARGO_REGISTRIES_TAKUMI_GUARD_TOKEN = "anonymous";

    # Takumi Guard refuses only packages already known to be malicious, and those are mostly found and pulled within
    # days of publication, so versions younger than a week are not installed.
    NPM_CONFIG_MIN_RELEASE_AGE = "7"; # days
    PNPM_CONFIG_MINIMUM_RELEASE_AGE = "10080"; # minutes
    UV_EXCLUDE_NEWER = "7 days";
  };

  # Also in uv's own config, which uvx and uv started from a GUI app read without the shell's environment.
  xdg.configFile."uv/uv.toml".text = ''
    exclude-newer = "7 days"

    [[index]]
    url = "${pypi}"
    default = true
  '';

  home.file.".bunfig.toml".text = ''
    [install]
    minimumReleaseAge = 604800 # seconds
  '';

  home.file.".gemrc".text = ''
    :sources:
    - ${rubygems}
  '';

  home.file.".cargo/config.toml".text = ''
    [source.crates-io]
    replace-with = "takumi-guard"

    [registries.takumi-guard]
    index = "sparse+https://crates.flatt.tech/"
    credential-provider = "cargo:token"
  '';

  # Written with each tool's config command instead of linking its file, which those commands also fill with
  # credentials. packagist.org is turned off, or Composer may fetch a refused package from it directly.
  home.activation.packageRegistryMirrors = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${pkgs.bundler}/bin/bundle config set --global mirror.https://rubygems.org ${rubygems}
    run ${composer} config --global repositories.takumi-guard composer https://packagist.flatt.tech
    run ${composer} config --global repositories.packagist.org false
    run ${composer} config --global policy.ignore-unreachable false
  '';
}
