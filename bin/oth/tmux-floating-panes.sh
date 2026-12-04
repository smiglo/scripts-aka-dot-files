#!/usr/bin/env bash

resize-center() { # {{{
  local pane_id=$1
  tmux \
    set-option -p -u -t "$pane_id" @float_saved_geom \; \
    resize-pane -t "$pane_id" -x 75% -y 75% \; \
    move-pane -t "$pane_id" -P center
} # }}}
pane-info() { # {{{
  local pane_id=$1
  IFS=$'\t' read -r is_float this_pane_id < <(
    tmux display-message -p -t "$pane_id" $'#{pane_floating_flag}\t#{pane_id}'
  )
} # }}}

mode=$1; shift
pane_id=${1:-$TMUX_PANE}; shift
[[ $pane_id == '-' ]] && pane_id=$TMUX_PANE

case $mode in
resize) # {{{
  pane-info $pane_id
  [[ $is_float == 1 ]] || exit 0
  resize-center $pane_id;; # }}}
toggle) # {{{
  pane-info $pane_id
  if [[ $is_float != 1 ]]; then
    $SCRIPT_PATH/bin/oth/tmux-floating-panes.sh switch
    exit 0
  fi
  IFS=$'\t' read -r cur_x cur_y cur_w cur_h win_w saved_geom < <(
    tmux display-message -p -t "$pane_id" $'#{pane_x}\t#{pane_y}\t#{pane_width}\t#{pane_height}\t#{window_width}\t#{@float_saved_geom}'
  )
  if [[ -n "$saved_geom" ]]; then
    case $saved_geom in
    center)
      resize-center $pane_id;;
    *)
      IFS=: read -r orig_x orig_y orig_w orig_h <<< "$saved_geom"
      tmux \
        set-option -p -u -t "$pane_id" @float_saved_geom \; \
        resize-pane -t "$pane_id" -x "$orig_w" -y "$orig_h" \; \
        move-pane -t "$pane_id" -X "$orig_x" -Y "$orig_y";;
    esac
  else
    ((--cur_y, --cur_x, ++cur_h, ++cur_w))
    min_count=$(tmux list-panes -F '#{pane_id} #{pane_floating_flag} #{@float_saved_geom}' | \
      awk -v self="$pane_id" '$1 != self && $2 == "1" && $3 != "" { c++ } END { print c+0 }')
    min_w=${TMUX_FLOATING_PANE_MIN_W:-80}
    min_h=${TMUX_FLOATING_PANE_MIN_H:-4}
    ((target_x = win_w - min_w))
    ((target_y = 1 + min_count))
    tmux set-option -p -t "$pane_id" @float_saved_geom "${cur_x}:${cur_y}:${cur_w}:${cur_h}" \; \
        move-pane -t "$pane_id" -X "$target_x" -Y "$target_y" \; \
        resize-pane -t "$pane_id" -x "$min_w" -y "$min_h" \; \
        select-pane -l
  fi;; # }}}
switch) # {{{
  pane-info $pane_id
  list=() i=0
  while IFS=$'\t' read -r pane_id; do
    [[ -z "$pane_id" ]] && continue
    list+=( $pane_id )
  done < <(
    tmux list-panes -f '#{==:#{pane_floating_flag},1}' \
      -F $'#{pane_id}'
  )
  (( ${#list[@]} )) || exit 0
  if [[ $is_float == 1 ]]; then
    for ((i=0; i<${#list[@]}; ++i)); do
      [[ ${list[i]%%:*} == $this_pane_id ]] && break
    done
  fi
  pane_id=${list[(i+${#list[@]}-1)%${#list[@]}]}
  action=( select-pane -t $pane_id )
  tmux "${action[@]}";; # }}}
browse-menu) # {{{
  pane-info $pane_id
  if [[ $is_float == 1 ]]; then
    $SCRIPT_PATH/bin/oth/tmux-floating-panes.sh toggle
    exit 0
  fi
  menu_args=()
  idx=1
  while IFS=$'\t' read -r pane_id pane_index cur_path cur_cmd saved_geom; do
    [[ -z "$pane_id" ]] && continue
    short_path="${cur_path/#$HOME/\~}"
    state_tag=" "
    [[ -n "$saved_geom" ]] && state_tag="▪"
    label="$state_tag .$pane_index  $short_path"
    if [[ -n "$cur_cmd" && "$cur_cmd" != "bash" ]]; then
      label+="  [$cur_cmd]"
    fi
    if (( idx <= 9 )); then
      key="$idx"
    elif (( idx <= 35 )); then
      printf -v key "\\$(printf '%03o' $(( 87 + idx )))"
    else
      key=""
    fi
    (( ++idx ))
    action="select-pane -t $pane_id"
    if [[ -n "$saved_geom" ]]; then
      action+=" ; run-shell \"$SCRIPT_PATH/bin/oth/tmux-floating-panes.sh toggle $pane_id\""
    fi
    menu_args+=( "$label" "$key" "$action" )
  done < <(
    tmux list-panes -f '#{==:#{pane_floating_flag},1}' \
      -F $'#{pane_id}\t#{pane_index}\t#{pane_current_path}\t#{pane_current_command}\t#{@float_saved_geom}'
  )
  (( ${#menu_args[@]} )) || exit 0
  tmux display-menu -T "#[align=centre] Floating Panes " -x C -y C "${menu_args[@]}";; # }}}
esac
