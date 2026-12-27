# VS Code settings and extensions, in place of Settings Sync. The app itself comes from Homebrew.
{ config, pkgs, dotfiles, ... }:
let
  userDir = "Library/Application Support/Code/User";
in
{
  programs.vscode = {
    enable = true;
    package = null;

    profiles.default = {
      extensions = with pkgs.nix-vscode-extensions.vscode-marketplace-release; [
        alefragnani.bookmarks
        andrewrazumovsky.vscode-styled-jsx-languageserver
        anthropic.claude-code
        arjun.swagger-viewer
        asvetliakov.snapshot-tools
        bierner.markdown-mermaid
        biomejs.biome
        bmewburn.vscode-intelephense-client
        bocovo.prisma-erd-visualizer
        bpruitt-goddard.mermaid-markdown-syntax-highlighting
        bradlc.vscode-tailwindcss
        bung87.rails
        bung87.vscode-gemfile
        chrmarti.regex
        codezombiech.gitignore
        dbaeumer.vscode-eslint
        ddot.vscode-ast
        docker.docker
        donjayamanne.githistory
        dsznajder.es7-react-js-snippets
        eamodio.gitlens
        editorconfig.editorconfig
        esbenp.prettier-vscode
        fabiospampinato.vscode-todo-plus
        formulahendry.code-runner
        gerane.theme-solarized-dark
        github.vscode-github-actions
        github.vscode-pull-request-github
        hediet.vscode-drawio
        humao.rest-client
        ibm.output-colorizer
        ijs.emotionsnippets
        ionutvmi.path-autocomplete
        jebbs.plantuml
        lihui.vs-color-picker
        mariusalchimavicius.json-to-ts
        mblode.twig-language-2
        mechatroner.rainbow-csv
        mhutchie.git-graph
        mikestead.dotenv
        mkxml.vscode-filesize
        mosapride.zenkaku
        mquandalle.graphql
        ms-azuretools.vscode-containers
        ms-ceintl.vscode-language-pack-ja
        ms-playwright.playwright
        ms-vscode-remote.remote-containers
        ms-vscode.live-server
        ms-vsliveshare.vsliveshare
        mylesmurphy.prettify-ts
        naumovs.node-modules-resolve
        oderwat.indent-rainbow
        orta.vscode-jest
        prisma.prisma
        redhat.vscode-commons
        redhat.vscode-yaml
        rexshi.phpdoc-comment-vscode-plugin
        rust-lang.rust-analyzer
        ryu1kn.text-marker
        shardulm94.trailing-spaces
        sianglim.slim
        sirtori.indenticator
        snipsnapdev.snipsnap-vscode
        steoates.autoimport
        streetsidesoftware.code-spell-checker
        styled-components.vscode-styled-components
        stylelint.vscode-stylelint
        svelte.svelte-vscode
        tamasfe.even-better-toml
        vscode-icons-team.vscode-icons
        vscodevim.vim
        wix.vscode-import-cost
        xdebug.php-debug
        zxh404.vscode-proto3
      ];
    };
  };

  # Linked to the working tree, not set through the module, so that changes made from the UI land in the repository.
  home.file."${userDir}/settings.json".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/vscode/settings.json";
  home.file."${userDir}/keybindings.json".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/vscode/keybindings.json";

  # Linked as files because they are JSON with comments, which the module's snippet options cannot read.
  home.file."${userDir}/snippets/javascript.json".source = ../../../vscode/snippets/javascript.json;
  home.file."${userDir}/snippets/javascriptreact.json".source =
    ../../../vscode/snippets/javascriptreact.json;
}
