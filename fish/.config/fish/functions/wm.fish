function wm --description 'Detached tmux session per repo: claude left, shell right'
    if test (count $argv) -eq 0
        echo "usage: wm <repo-path>..." >&2
        return 1
    end
    for arg in $argv
        set -l dir (realpath $arg 2>/dev/null)
        if not test -d "$dir"
            echo "$arg: not a directory" >&2
            continue
        end
        # tmux forbids . and : in session names
        set -l name (basename $dir | string replace -a -r '[.:]' _)
        if tmux has-session -t "=$name" 2>/dev/null
            echo "$name: already running"
            continue
        end
        tmux new-session -d -s $name -c $dir
        # Typed into a shell so quitting claude leaves a shell, not a dead pane
        tmux send-keys -t "=$name:" claude Enter
        # -d keeps focus on the claude pane
        tmux split-window -h -d -t "=$name:" -c $dir
        echo "$name: started"
    end
end
