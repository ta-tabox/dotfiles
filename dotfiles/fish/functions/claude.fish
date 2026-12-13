# ~/.config/fish/functions/claude.fish
function claude --description 'Claude Code を共有設定レイヤー付きで起動する'
    set -l shared "$DOTFILES_ROOT/claude/settings.shared.json"
    if test -n "$DOTFILES_ROOT"; and test -f "$shared"
        # claude remote-control はサブコマンドより前の --settings を受け付けないので、サブコマンドの後ろに置く
        if test "$argv[1]" = remote-control
            command claude remote-control --settings "$shared" $argv[2..-1]
        else
            command claude --settings "$shared" $argv
        end
    else
        command claude $argv
    end
end
