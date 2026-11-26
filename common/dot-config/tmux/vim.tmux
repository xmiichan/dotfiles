setw -g mode-keys vi

is_editor="ps -o state= -o comm= -t '#{pane_tty}' | grep -iqE '^[^TXZ ]+ +(\\S+\\/)?(g?(view|n?vim?x?)(diff)?|emacs(client)?(-[0-9.]+)?)$'"
is_float="if -F '#{pane_floating_flag}'"

# pane navigation
bind-key -n 'M-h' if-shell "$is_editor" 'send-keys M-h' 'select-pane -LZ'
bind-key -n 'M-j' if-shell "$is_editor" 'send-keys M-j' 'select-pane -DZ'
bind-key -n 'M-k' if-shell "$is_editor" 'send-keys M-k' 'select-pane -UZ'
bind-key -n 'M-l' if-shell "$is_editor" 'send-keys M-l' 'select-pane -RZ'

# pane resize
## resize-pane on floating panes corrupts the tiled layout in tmux 3.7
bind-key -n 'M-H' if-shell "$is_editor" 'send-keys M-H' "$is_float 'resize-pane -R -5' 'resize-pane -L 5'"
bind-key -n 'M-J' if-shell "$is_editor" 'send-keys M-J' "resize-pane -D 5"
bind-key -n 'M-K' if-shell "$is_editor" 'send-keys M-K' "$is_float 'resize-pane -D -5' 'resize-pane -U 5'"
bind-key -n 'M-L' if-shell "$is_editor" 'send-keys M-L' "resize-pane -R 5"

# pane swap/move
bind-key -n 'C-M-h' if-shell "$is_editor" 'send-keys C-M-h' "$is_float 'move-pane -L 5' 'swap-pane -s \"{left-of}\"'"
bind-key -n 'C-M-j' if-shell "$is_editor" 'send-keys C-M-j' "$is_float 'move-pane -D 1' 'swap-pane -s \"{down-of}\"'"
bind-key -n 'C-M-k' if-shell "$is_editor" 'send-keys C-M-k' "$is_float 'move-pane -U 1' 'swap-pane -s \"{up-of}\"'"
bind-key -n 'C-M-l' if-shell "$is_editor" 'send-keys C-M-l' "$is_float 'move-pane -R 5' 'swap-pane -s \"{right-of}\"'"
bind-key -n 'M--' "$is_float 'move-pane -P backward"
bind-key -n 'M-+' "$is_float 'move-pane -P forward'"

# pane splitting
bind-key -n 'M-_' split-pane -v -c "#{pane_current_path}"
bind-key -n 'M-|' split-pane -h -c "#{pane_current_path}"

# copy mode
bind-key -T copy-mode-vi v   send-keys -X begin-selection
bind-key -T copy-mode-vi y   send-keys -X copy-selection-and-cancel
bind-key -T copy-mode-vi Y   send-keys -X copy-line
bind-key -T copy-mode-vi V   send-keys -X select-line
bind-key -T copy-mode-vi C-v send-keys -X rectangle-toggle
