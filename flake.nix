{
  description = "Editor-independent durable messaging for Codex and Claude sessions";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" ];
      forAllSystems = function:
        nixpkgs.lib.genAttrs systems (system: function (import nixpkgs { inherit system; }));
      packagesFor = pkgs:
        let
          wakeLua = pkgs.luajit.withPackages (p: [ p.luafilesystem p.lua-cjson ]);
          inboxAwarenessHook = pkgs.writeShellApplication {
            name = "llmsend-inbox-awareness-hook";
            runtimeInputs = [ pkgs.coreutils pkgs.findutils pkgs.git pkgs.jq ];
            text = builtins.readFile ./skills/llmsend/scripts/inbox-awareness-hook;
          };
          inboxMonitor = pkgs.writeShellApplication {
            name = "llmsend-inbox-monitor";
            runtimeInputs = [ pkgs.coreutils ];
            text = builtins.readFile ./skills/llmsend/scripts/inbox-monitor;
          };
          notifySession = pkgs.writeShellApplication {
            name = "llmsend-notify-session";
            # Herdr must be the caller's session-aware installed client. Do not
            # pull a second server version into this notification wrapper.
            # jq and gawk serve the herdr-core backend (hc-notify); hc itself
            # comes from LLMSEND_HC or the caller's PATH, like herdr.
            runtimeInputs = [ pkgs.coreutils pkgs.jq pkgs.gawk pkgs.websocat wakeLua ]
              ++ pkgs.lib.optionals pkgs.stdenv.hostPlatform.isLinux [ pkgs.iproute2 ];
            text = ''
              export LLMSEND_SCRIPT_DIR=${./skills/llmsend/scripts}
            '' + builtins.readFile ./skills/llmsend/scripts/notify-session;
          };
          blockPromptInjectionHook = pkgs.writeShellApplication {
            name = "llmsend-block-prompt-injection-hook";
            runtimeInputs = [ pkgs.coreutils pkgs.gnugrep pkgs.jq ];
            text = builtins.readFile ./skills/llmsend/scripts/block-prompt-injection-hook;
          };
          writeNote = pkgs.writeShellApplication {
            name = "llmsend-write-note";
            runtimeInputs = [ pkgs.coreutils pkgs.gawk pkgs.gnused pkgs.jq pkgs.websocat wakeLua ]
              ++ pkgs.lib.optionals pkgs.stdenv.hostPlatform.isLinux [ pkgs.iproute2 ];
            text = ''
              export LLMSEND_SCRIPT_DIR=${./skills/llmsend/scripts}
            '' + builtins.readFile ./skills/llmsend/scripts/write-note;
          };
          inboxRemind = pkgs.writeShellApplication {
            name = "llmsend-inbox-remind";
            # jq and gawk serve herdr-core targets, which run hc-notify; hc itself
            # comes from LLMSEND_HC or the caller's PATH.
            runtimeInputs = [ pkgs.coreutils pkgs.websocat pkgs.jq pkgs.gawk wakeLua ];
            text = ''
              export LLMSEND_SCRIPT_DIR=${./skills/llmsend/scripts}
            '' + builtins.readFile ./skills/llmsend/scripts/inbox-remind;
          };
        in {
          inherit inboxAwarenessHook inboxMonitor notifySession blockPromptInjectionHook writeNote inboxRemind;
          default = pkgs.symlinkJoin {
            name = "llmsend-tools";
            paths = [ inboxAwarenessHook inboxMonitor notifySession blockPromptInjectionHook writeNote inboxRemind ];
          };
        };
    in {
      packages = forAllSystems packagesFor;

      checks = forAllSystems (pkgs:
        let packages = packagesFor pkgs;
        in {
          package = packages.default;
          # The packaged helper reaches its herdr-core backend with no inherited
          # PATH (as under a system service) and submits a wake through hc.
          notify-session-hc = pkgs.runCommand "llmsend-notify-session-hc" { } ''
            export HOME="$TMPDIR/home"
            mkdir -p "$HOME/p/inbox"
            printf 'note\n' > "$HOME/p/inbox/n.md"
            cat > hc <<EOF
            #!${pkgs.bash}/bin/bash
            case \$1 in
              ls) printf '{"terminals":[{"address":"t5","state":"live","agent":"codex","status":"idle","cwd":"%s","where":"p / AI"}]}' "$HOME/p" ;;
              read) printf 'output\n\n› \n\n  model · ~/p\n' ;;
              send) printf '%s\n' "\$*" > "$TMPDIR/sent"; echo '{"turn":1}' ;;
            esac
            EOF
            chmod +x hc
            result="$(${pkgs.coreutils}/bin/env -i HOME="$HOME" LLMSEND_HC="$PWD/hc" \
              LLMSEND_WAKE_STATE="$TMPDIR/state" ${packages.notifySession}/bin/llmsend-notify-session \
              p --wake "$HOME/p/inbox/n.md")"
            test "$(${pkgs.jq}/bin/jq -r .status <<< "$result")" = submitted
            ${pkgs.gnugrep}/bin/grep -q -- '--if idle --json t5' "$TMPDIR/sent"
            touch "$out"
          '';
          # The packaged idle-agent supervisor wakes a herdr-core agent with no
          # inherited PATH (as under its user service): first sight waits, the
          # next scan after the interval submits one wake through hc.
          inbox-remind-hc = pkgs.runCommand "llmsend-inbox-remind-hc" { } ''
            export HOME="$TMPDIR/home"
            mkdir -p "$HOME/p/inbox"
            printf 'note\n' > "$HOME/p/inbox/n.md"
            cat > hc <<EOF
            #!${pkgs.bash}/bin/bash
            case \$1 in
              ls) printf '{"terminals":[{"address":"t5","state":"live","agent":"codex","status":"idle","cwd":"%s","where":"p / AI"}]}' "$HOME/p" ;;
              read) printf 'output\n\n› \n\n  model · ~/p\n' ;;
              send) printf '%s\n' "\$*" > "$TMPDIR/sent"; echo '{"turn":1}' ;;
            esac
            EOF
            chmod +x hc
            printf '{"version":1,"interval_seconds":1,"state_dir":"%s","projects":[{"project":"%s","agent":"p"}]}' \
              "$TMPDIR/state" "$HOME/p" > config.json
            chmod 600 config.json
            remind() {
              ${pkgs.coreutils}/bin/env -i HOME="$HOME" LLMSEND_HC="$PWD/hc" LLMSEND_WAKE_STATE="$TMPDIR/wake" \
                LLMSEND_HC_OBSERVE_GAP=0 ${packages.inboxRemind}/bin/llmsend-inbox-remind --config "$PWD/config.json"
            }
            test "$(remind | ${pkgs.jq}/bin/jq -r '.projects[0].status')" = waiting
            ${pkgs.coreutils}/bin/sleep 1.1
            test "$(remind | ${pkgs.jq}/bin/jq -r '.projects[0].status')" = delivered
            ${pkgs.gnugrep}/bin/grep -q -- '--if idle --json t5' "$TMPDIR/sent"
            touch "$out"
          '';
          test = pkgs.stdenvNoCC.mkDerivation {
            pname = "llmsend-tests";
            version = "0.1.0";
            src = ./.;
            nativeBuildInputs = [ packages.inboxRemind pkgs.bash pkgs.coreutils pkgs.findutils pkgs.git pkgs.gnused pkgs.jq pkgs.ripgrep pkgs.websocat (pkgs.luajit.withPackages (p: [ p.luafilesystem p.lua-cjson ])) ];
            buildPhase = ''
              runHook preBuild
              cp -R "$src" work
              chmod -R u+w work
              patchShebangs work
              cd work
              ./test
              llmsend-inbox-remind --about > /dev/null
              runHook postBuild
            '';
            installPhase = ''
              mkdir -p "$out"
              printf 'llmsend tests passed\n' > "$out/result"
            '';
          };
        });

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          packages = [ pkgs.bash pkgs.coreutils pkgs.findutils pkgs.git pkgs.gnused pkgs.jq pkgs.ripgrep pkgs.websocat (pkgs.luajit.withPackages (p: [ p.luafilesystem p.lua-cjson ])) ];
        };
      });
    };
}
