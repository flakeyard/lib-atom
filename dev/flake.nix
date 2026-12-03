{
  description = "lib-atom: the tests of the library and the checks of this repository.";

  inputs = {
    nixpkgs.url = "git+https://github.com/NixOS/nixpkgs?ref=nixos-26.11&rev=3fa8acbc070dd90e4fca0ddf94ed5d7a891c889b&shallow=1";
    flake-parts = {
      url = "git+https://github.com/hercules-ci/flake-parts?ref=main&rev=ea2630b7470978622c7689a1ff75d2b389175399&shallow=1";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    treefmt-nix = {
      url = "git+https://github.com/numtide/treefmt-nix?ref=main&rev=36bb2486e0426bb2b4bee60f62378aa45f8a74e2&shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    git-hooks = {
      url = "git+https://github.com/cachix/git-hooks.nix?ref=master&rev=26f3f17f0d64137a569aa30ad953a59ab6662be2&shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    atom-data-formats = {
      url = "git+https://github.com/flakeyard/atom-data-formats?ref=v0&rev=8d4ea8f6d1f23091c9aa8fc05c80f3e9891dd017&shallow=1";
      inputs.treefmt-nix.follows = "treefmt-nix";
      inputs.git-hooks.follows = "git-hooks";
    };
    atom-markdown = {
      url = "git+https://github.com/flakeyard/atom-markdown?ref=v0&rev=fad5a22ad9af0e7772a6fe237256f42547e10850&shallow=1";
      inputs.treefmt-nix.follows = "treefmt-nix";
      inputs.git-hooks.follows = "git-hooks";
    };
    atom-text = {
      url = "git+https://github.com/flakeyard/atom-text?ref=v0&rev=05470dc05e3a5da8862f593a8a3aa048080a338c&shallow=1";
      inputs.git-hooks.follows = "git-hooks";
    };
    atom-workflows = {
      url = "git+https://github.com/flakeyard/atom-workflows?ref=v0&rev=ff0cb38bfa63d399f3666e28b512f4d748e5b505&shallow=1";
      inputs.git-hooks.follows = "git-hooks";
    };
    atom-nix = {
      url = "git+https://github.com/flakeyard/atom-nix?ref=v0&rev=35440f2d2dc96d816efaafd5b7e68a7dd4c49153&shallow=1";
      inputs.treefmt-nix.follows = "treefmt-nix";
      inputs.git-hooks.follows = "git-hooks";
    };
    atom-shell = {
      url = "git+https://github.com/flakeyard/atom-shell?ref=v0&rev=909b058c8ac9bcbf94e4a0bac561e430c104a1dc&shallow=1";
      inputs.treefmt-nix.follows = "treefmt-nix";
      inputs.git-hooks.follows = "git-hooks";
    };
    atom-workspace.url = "git+https://github.com/flakeyard/atom-workspace?ref=v0&rev=900775cdcb5642ff1bc573f4020a852904cb45ce&shallow=1";
    import-tree.url = "git+https://github.com/vic/import-tree?ref=main&rev=eb1b52eaecc57f7c136d07ae8a93e724dfecac46&shallow=1";
  };

  outputs =
    inputs:
    let
      # The root of the repository; every other file reaches it as the module
      # argument root.
      root = ../.;
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      # The library as atoms get it: the outputs of its flake, which has no
      # inputs. An input path:.. would leave the directory of this flake,
      # which the pin form of action-flake-lock forbids for path inputs.
      library = (import (root + "/flake.nix")).outputs { };
      # internal/testing for atom-example in dev/fixtures/atom, an atom that
      # takes lib-atom as atoms do, with this flake's treefmt-nix and
      # git-hooks, as with follows, and atom-workspace in every fixture.
      # example breaks the atom on purpose, for the tests that show that the
      # generated checks fail.
      example = root + "/dev/fixtures/atom";
      testingFor =
        settings:
        import (root + "/internal/testing") {
          inherit inputs systems;
          lib-atom = library.lib;
          root = example;
          atom =
            given:
            (import (example + "/flake.nix")).outputs (
              {
                inherit (inputs) treefmt-nix git-hooks;
                lib-atom = library;
                example = settings;
              }
              // given
            );
          imports = [ inputs.atom-workspace.flakeModules.default ];
        };
    in
    inputs.flake-parts.lib.mkFlake
      {
        # The project is the whole repository, not dev/.
        inputs = inputs // {
          self = inputs.self // {
            outPath = root;
          };
        };
      }
      {
        inherit systems;
        imports = [
          inputs.atom-data-formats.flakeModules.default
          inputs.atom-markdown.flakeModules.default
          inputs.atom-text.flakeModules.default
          inputs.atom-workflows.flakeModules.default
          inputs.atom-nix.flakeModules.default
          inputs.atom-shell.flakeModules.default
          inputs.atom-workspace.flakeModules.default
          # Every file under nix/ is a flake-parts module.
          (inputs.import-tree ./nix)
        ];
        # The default configurations of the atoms apply (FY-0037, FY-0044).
        workspace.forbidToolConfigs = true;
        _module.args = {
          inherit root testingFor;
          # The repository as a flake gives a project its source: a store path
          # as a string with context, already in the store that evaluates this
          # flake.
          repository = inputs.self.sourceInfo.outPath;
          testing = testingFor { };
          lib-atom = library.lib;
        };
        # The fixtures break the rules of atoms on purpose; the tests check
        # them.
        perSystem = {
          pre-commit.settings.excludes = [ "^dev/fixtures/" ];
          treefmt.settings.excludes = [ "dev/fixtures/*" ];
        };
      };
}
