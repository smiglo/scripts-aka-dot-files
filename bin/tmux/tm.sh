#!/usr/bin/env bash
# vim: fdl=0

getPanesPaths() { # {{{
  local entriesList="$(\
    tmux list-panes -t "$1" -F ':#{pane_current_path}:' \
    | sed -e 's/::/~/g' -e 's/://g' \
    | tr '\n' ':' \
    | sed -e 's/:$//')"
  declare -a entry
  local e= k= m=
  readarray -d':' -t entry < <(echo -n "$entriesList")
  for e in ${!entry[*]}; do
    k=
    for m in ${!pathMap[*]}; do
      (( ${#m} > ${#k} )) || continue
      if [[ ( ${entry[$e]} == $m || ${entry[$e]} == $m/* ) ]]; then
        k=$m
      fi
    done
    [[ -n $k ]] || continue
    entry[$e]=${pathMap[$k]}${entry[$e]#$k}
  done
  printf "%s:" "${entry[@]}" | sed 's/:$/\n/'
} # }}}
is-installed tmux || exit 1
buffers_path="$APPS_CFG_PATH/tmux/buffers" layouts_path="$APPS_CFG_PATH/tmux/layouts"
lFile="$layouts_path/l.layout"
[[ ! -z $APPS_CFG_PATH ]] || die "env not initialized"
if [[ $1 == '@@' ]]; then # {{{
  if [[ $2 == 1 ]]; then # {{{
    compl-get-args <$0
    echo " ss se sd sr pa" # }}}
  else # {{{
    if false; then
      :
    elif [[ $@ =~ (f|float)\ (t|toggle) ]]; then
      echo "-m --minimize -r --restore"
    elif [[ $@ =~ (f|float)\ (s|switch) ]]; then
      echo "-k --kill"
    else
      case ${4#--} in
      attach | -a) # {{{
        tmux list-sessions -F '#S';; # }}}
      b-restore) # {{{
        [[ -e $buffers_path ]] && $(cd $buffers_path; ls -Ad *);; # }}}
      env | -e) # {{{
        echo " -w -v"
        tmux show-environment -g | awk -F'=' '/^[A-Z].*=/ && !/=\(\)/{print $1}';; # }}}
      float | f) # {{{
        echo "b browse r resize s switch t toggle";; # }}}
      is-ssh) # {{{
        echo "--pid";; # }}}
      layout | l) # {{{
        echo "--swap -s"
        echo "orig o next n prev p save s even-horizontal even-vertical main-horizontal h main-vertical v tiled";; # }}}
      l-dump | l-restore | l-edit | ld | lr) # {{{
        case $3 in
        --file) # {{{
          echo "-"
          ignoreCheck=false
          case ${4#--} in
          l-dump | ld) ignoreCheck=true;;
          esac
          ( $ignoreCheck || [[ -e "$layouts_path/l.layout" ]] ) && echo "l"
          ( $ignoreCheck || [[ -e "$layouts_path/predefined.layout" ]] ) && echo "predefined"
          ( $ignoreCheck || [[ -e "$TMUX_SESSION_PATH/windows.save" ]] ) && echo "windows.save"
          get-file-list '*.layout' | sed -e 's/^/.\//' -e 's/\.layout//g'
          get-file-list -d --pwd $layouts_path '*.layout' | head -n4 | sed -e 's/\.layout//g'
          exit;; # }}}
        --check) # {{{
          echo "PATH"
          exit;; # }}}
        *) # {{{
          case ${4#--} in
          l-dump | l-restore | ld | lr)
            echo "--all -v --check --file . --add-disabled - $(tmux display-message -pF '#S #S:* #S:#W')";;
          l-edit)
            echo "--file .";;
          esac;; # }}}
        esac;;& # }}}
      l-dump | ld) # {{{
        echo "--paths --no-paths --ignore-backup -d --default -w"
        [[ -e $lFile ]] && awk '!/^#/ && /^[^:]* /{print $1}' "$lFile";; # }}}
      l-restore | lr) # {{{
        echo "--all-all --cd --acd --mcd --no-cd --match -d --default -w -wd --choose --dst --set-pane-1 --no-pane-1 --set-cd-all"
        [[ " $@ " =~ \ --file\ +([^\ ]+) ]] && lFile="${BASH_REMATCH[1]}"
        case $lFile in
        l)            lFile="$layouts_path/l.layout";;
        predefined)   lFile="$layouts_path/predefined.layout";;
        windows.save) lFile="$TMUX_SESSION_PATH/$lFile";;
        */*)          ;;
        -)            ;;
        *)            lFile="$layouts_path/$lFile";;
        esac
        [[ -e "$lFile" ]] && sed -e '/^#/d' -e '/^-/d' $lFile | awk '{print $1}';; # }}}
      pane) # {{{
        case $3 in
        \?\?)   tmux list-panes -a -F '#T' | while read p; do printf "%q\n" "$p"; done;;
        \?)     tmux list-panes -s -F '#T' | while read p; do printf "%q\n" "$p"; done;;
        --pane) echo "?? ? $(tmux list-windows -a -F '#S:#I')";;
        [0-9]) # {{{
          case $5$6$7 in
          [A-Z]*:[0-9]*) tmux list-panes -t $5$6$7 -F '#T'  | while read p; do printf "%q\n" "$p"; done;;
          esac;; # }}}
        *) echo "- nl";;
        esac;; # }}}
      pane+pid) # {{{
        echo "-v"
        tmux list-panes    -F '.#P'
        tmux list-panes -s -F ':#I.#P'
        tmux list-panes -a -F '#S:#I.#P';; # }}}
      pane-sig-f) # {{{
        echo "--init"
        tmux list-panes    -F '.#P'
        tmux list-panes -s -F ':#I.#P'
        tmux list-panes -a -F '#S:#I.#P';; # }}}
      path | -p) # {{{
        echo "@@-d";; # }}}
      pids) # {{{
        echo "-a -s -f +fzf";; # }}}
      session) # {{{
        echo "-s --save -d --delete -e --edit -r --restore";; # }}}
      switch) # {{{
        echo "--get"
        tmux list-panes -a -F '#S:#I.#P';; # }}}
      sr) # {{{
        lFile="$TMUX_SESSION_PATH/windows.save"
        if [[ -e "$lFile" ]]; then
          sed -n -e '/^-/d' -e '/^#/p' $lFile | awk '{print $2}' | sed -e 's/^[^:]*:\(.*\)/\L\1/'
          sed    -e '/^-/d' -e '/^#/d' $lFile | awk '{print $1}' | sed -e 's/^[^:]*:\(.*\)/\L\1/'
        fi;; # }}}
      *) # {{{
        echo "---";; # }}}
      esac
    fi
  fi # }}}
  exit 0
fi # }}}
title= inBackground=false utils= nest=false cmd= silent=false
if [[ -z $1 ]]; then # {{{
  if [[ -n $TMUX ]]; then
    if [[ -e "./.layout" ]]; then
      $0 l-dump . --ignore-backup "last"
      set -- --l-restore . -d
    else
      set -- --session --save
    fi
  else
    pgrep tmux >/dev/null 2>&1 || tmux ls >/dev/null 2>&1 || $SCRIPT_PATH/bin/tmux/tmux-startup.sh
    $0 monitors
    set -- attach
  fi
fi # }}}
case $1 in # {{{
pa) shift; set -- pids -a "$@";;
ss) shift; set -- session --save "$@";;
se) shift; set -- session --edit "$@";;
sd) shift; set -- session --delete "$@";;
sr) shift; set -- session --restore "$@";;
esac # }}}
while [[ ! -z $1 ]]; do # {{{
  case ${1#--} in
  attach    | -a | \
  buffers   | -b | \
  b-dump         | \
  b-restore      | \
  env       | -e | \
  exec           | \
  float     |  f | \
  install        | \
  is-ssh         | \
  layout    | l  | \
  l-dump    | ld | \
  l-restore | lr | \
  l-edit         | \
  monitors  |  m | \
  pane           | \
  pane+pid       | \
  pane-sig-f     | \
  path      | -p | \
  pids           | \
  session        | \
  switch         | \
  uniq-name      )
    case $1 in # {{{
    -a) utils='attach';;
    -p) utils='path';;
    -b) utils='buffers';;
    -e) utils='env';;
    -f | f) utils='float';;
    l)  utils='layout';;
    ld) utils='l-dump';;
    lr) utils='l-restore';;
    m)  utils='monitors';;
    *)  utils="${1#--}";
    esac # }}}
    shift; break;;
  -d)             inBackground=true;;
  -n | --nest)    nest=true;;
  -s)             silent=true;;
  *)              break;;
  esac
  shift
done # }}}
[[ -n $utils ]] || exit 1
var= i= buffer_fix='buffer'
case $utils in
attach) # {{{
  var=${1^^}
  if [[ -z $var ]] || ! tmux has-session -t $var 1>/dev/null 2>&1; then
    [[ -e $TMP_PATH/.tmux_last_session.$USER ]] && var="$(< $TMP_PATH/.tmux_last_session.$USER)"
    if [[ -z $var ]] || ! tmux has-session -t $var 1>/dev/null 2>&1; then
      var=${TMUX_SESSION_DEFAULT:-'MAIN'}
    fi
  fi
  ! tmux has-session -t $var >/dev/null 2>&1 && die "Session [$var] not found"
  if [[ -n $TMUX ]]; then
    [[ -z $var ]] && exit 1
    if $nest; then
      tmux set-option -t "$var" -q @master_pane $TMUX_SESSION
      tmux set-option -t "$(tmux display-message -p -t $TMUX_PANE -F '#S:#I')" -qw @marked_pane $(tmux display-message -p -t $TMUX_PANE -F '#P')
      set-title --from-tmux "$(tmux display-message -p -t $TMUX_PANE -F '#S:#I')" "$var"
      TMUX= tmux attach-session -t "$var"
    else
      tmux switch-client -t "$var"
    fi
  else
    cmd=( tmux attach )
    $0 is-ssh && cmd=(exec "${cmd[@]}" )
    [[ ! -z $var ]] && cmd+=( -t "$var")
    "${cmd[@]}"
  fi;; # }}}
buffers) # {{{
  buffers_path=$RUNTIME_PATH/tmux-buffers
  tmp_buffer_file=$TMP_MEM_PATH/tmux-organize.tmp
  to_remove=" $(tmux list-buffers -F '#{buffer_name}' | tr '\n' ' ') "
  tmux list-buffers -F '#{buffer_name}: #{buffer_sample}' | sed 's/^/pick /' >$tmp_buffer_file # {{{
  if [[ $(cd $buffers_path; echo .*.buffer) != '.*.buffer' ]]; then # {{{
    (
      echo
      echo "# Stored, hidden buffers:"
      for i in $(cd $buffers_path; ls .*.buffer | sed -e 's/^\.//' -e 's/\.buffer//'); do
        echo "# unhide $i: $(head -n1 $buffers_path/.$i.buffer)"
      done
    ) >>$tmp_buffer_file
  fi # }}}
  # Description # {{{
  (
    echo
    echo "# Commands:"
    echo "# p, pick = leave buffer as it is"
    echo "# e, edit = edit buffer's name and content, and save if not starts with '$buffer_fix'"
    echo "# r, rename = rename buffer and save if not starts with '$buffer_fix'"
    echo "# d, drop = remove buffer, also from filesystem if was saved"
    echo "# h, hide = remove buffer, hide on filesystem if was saved"
    echo "# u, unhide = add stored, hidden buffer"
    echo "# a, add = add buffer and save if not starts with '$buffer_fix'"
    echo "# s, save = save buffer if not starts with '$buffer_fix'"
    echo
  ) >> $tmp_buffer_file # }}} # }}}
  vim $tmp_buffer_file || exit 0
  b_cmd=, b_name= b_buf= line= b_new_name=
  lines=()
  i=0
  while read line; do
    lines[$i]="$line"
    i=$(($i+1))
  done < <(sed -e '/^\s*$/ d' -e '/^#.*/ d' $tmp_buffer_file)
  i=0
  while [[ $i -lt ${#lines[*]} ]]; do # {{{
    line=${lines[$i]}
    i=$(($i+1))
    [[ -z $line ]] && continue
    b_cmd=$line b_name=$line b_buf=$line
    b_cmd=${b_cmd%% *}
    b_name=${b_name#$b_cmd} b_name=${b_name# } b_name=${b_name%%:*}
    b_buf=${b_buf#$b_cmd} b_buf=${b_buf# } b_buf=${b_buf#$b_name} b_buf=${b_buf#: }
    to_remove="${to_remove/ $b_name / }"
    case $b_cmd in # {{{
    p | pick) # {{{
      ;; # }}}
    d | drop) # {{{
      to_remove+="$b_name "
      ;; # }}}
    h | hide) # {{{
      to_remove+="@@$b_name "
      ;; # }}}
    u | unhide) # {{{
      mv $buffers_path/.$b_name.$buffer_fix $buffers_path/$b_name.$buffer_fix
      tmux load-buffer -b $b_name $buffers_path/$b_name.$buffer_fix
      ;; # }}}
    # Common: edit/rename/add: Make file header # {{{
    e | edit   | \
    r | rename | \
    a | add    )
      function=
      case $b_cmd in
        e | edit   ) function='edit';;
        r | rename ) function='rename';;
        a | add    ) function='add';;
      esac
      (
        echo "${b_name:-$buffer_fix-$(date +"$DATE_FMT")}"
        echo
        echo "# Buffer to $function:"
      ) >$tmp_buffer_file
      ;;& # }}}
    # Common: edit/rename: Do job # {{{
    e | edit   | \
    r | rename )
      function=
      case $b_cmd in
        e | edit   ) function='edit';;
        r | rename ) function='rename';;
      esac
      tmux show-buffer -b $b_name >>$tmp_buffer_file
      vim $tmp_buffer_file || continue
      b_new_name="$(head -n 1 $tmp_buffer_file)"
      [[ -z $b_new_name || $b_new_name == \#* ]] && continue
      [[ $function == 'rename' && $b_new_name == $b_name ]] && continue
      if [[ $b_new_name != $b_name ]]; then
        tmux show-buffer -b $b_new_name >/dev/null 2>&1 && continue
        tmux set-buffer -b $b_name -n $b_new_name
        rm -f $buffers_path/$b_name.$buffer_fix
        b_name=$b_new_name
      fi
      ;;& # }}}
    a | add) # {{{
      if [[ ! -z $b_buf ]]; then
        echo -en "$b_buf" >> $tmp_buffer_file
      else
        vim $tmp_buffer_file || continue
      fi
      b_name="$(head -n 1 $tmp_buffer_file)"
      [[ -z $b_name || $b_name == \#* ]] && continue
      ;;& # }}}
    # Common: edit/add: Load buffer from file # {{{
    e | edit | \
    a | add  )
      tail -n +4 $tmp_buffer_file >$tmp_buffer_file.tmp
      mv $tmp_buffer_file.tmp $tmp_buffer_file
      tmux load-buffer -b $b_name $tmp_buffer_file
      ;;& # }}}
    # Common: save/edit/rename/add: Save buffer # {{{
    s | save   | \
    e | edit   | \
    r | rename | \
    a | add    )
      [[ $b_name != $buffer_fix* ]] && tmux save-buffer -b $b_name $buffers_path/$b_name.$buffer_fix
      ;; # }}}
    esac # }}}
  done # }}}
  for b_name in $to_remove; do # {{{
    tmux delete-buffer -b ${b_name#@@} >/dev/null 2>&1
    if [[ $b_name != @@* ]]; then
      rm -f $buffers_path/$b_name.$buffer_fix
    else
      mv $buffers_path/${b_name#@@}.$buffer_fix $buffers_path/.${b_name#@@}.$buffer_fix
    fi
  done;;  # }}} # }}}
b-dump) # {{{
  if [[ ! -z $1 ]]; then
    buffers_path+="/$1"
    shift
  else
    buffers_path+="/$(date +"$DATE_FMT")"
  fi
  rm -rf $buffers_path;;& # }}}
b-restore) # {{{
  if [[ ! -z $1 ]]; then
    buffers_path+="/$1"
    shift
  else
    buffers_path+="/$(cd $buffers_path; ls -Adt * | tail -n1)"
  fi
  [[ ! -d $buffers_path ]] && die "Buffer directory [$buffers_path] does not exis"
  buffers_path+="/restore.backup";;& # }}}
b-restore | b-dump) # {{{
  mkdir -p $buffers_path
  var=0
  for i in $(tmux list-buffers -F '#{buffer_name}' | grep "^buffer[0-9]\+" | sort); do
    tmux save-buffer -b $i $buffers_path/buffer$(printf "%04d" "$var").$buffer_fix
    var=$(($var+1))
  done;;& # }}}
b-restore) # {{{
  buffers_path="${buffers_path%/*}"
  for i in $(tmux list-buffers -F '#{buffer_name}' | grep "^buffer[0-9]\+"); do
    tmux delete-buffer -b $i >/dev/null 2>&1
  done
  for i in $(cd $buffers_path; ls *.$buffer_fix); do
    tmux load-buffer -b ${i%.$buffer_fix} $buffers_path/$i
  done;; # }}}
env) # {{{
  pGlob='-g' verbose=false
  while [[ ! -z $1 ]]; do # {{{
    case $1 in
    -w) pGlob=;;
    -v) verbose=true;;
    *)  break;;
    esac; shift
  done # }}}
  while [[ ! -z $1 ]]; do # {{{
    i=$1 v= p=$pGlob w= e=; shift
    [[ $i == *=* ]] && v=${i#*=} && i=${i%%=*}
    w="$(tmux show-environment $p $i 2>/dev/null)"; e=$?
    if [[ $e != 0 ]]; then
      w="$(tmux show-environment $i 2>/dev/null)" && p=
    fi
    [[ $e == 0 ]] && echoe $verbose "Current value$([[ $p != '-g' ]] && echo " (-w)") : $w"
    if [[ -z $v ]]; then # {{{
      if [[ $1 == '-v' ]]; then
        shift && v=$1 && shift
      else
        v=${!i}
      fi
    fi # }}}
    tmux set-environment $p $i "$v"
    echoe $verbose "New value$([[ $p != '-g' ]] && echo " (-w)")     : $(tmux show-environment $p $i 2>/dev/null)"
  done;; # }}} # }}}
exec) # {{{
  [[ -n $TMUX ]] || exit 1
  [[ ! -z $1 ]] || exit 1
  message="$@"
  var="$TMUX_SESSION"
  w= p=
  for w in $(tmux list-windows -t $var | cut -d: -f1 ); do
    for p in $(tmux list-panes -t $var:$w | cut -d: -f1 ); do
      tmux send-keys -t $var:$w.$p -l "$message"
    done
  done;; # }}}
float) # {{{
  mode=
  case $1 in
  b | browse) mode="browse-menu";;
  r | resize) mode="resize";;
  s | switch) mode="switch";;
  t | toggle) mode="toggle";;
  esac; shift
  [[ -n $mode ]] || die "unknown mode"
  $SCRIPT_PATH/bin/tmux/tmux-floating-panes.sh "$mode" "$@";; # }}}
install) # {{{
  [[ -n $TMUX ]] || exit 1
  tmux run-shell "~/.tmux/plugins/tpm/scripts/update_plugin_prompt.sh";; # }}}
is-ssh) # {{{
  printPid=false
  while [[ ! -z $1 ]]; do
    case $1 in
    --pid) printPid=true;;
    esac; shift
  done
  cpid="$(tmux list-clients -F '#{client_activity} #{client_pid}' | sort | sed -n '$s/.* //p')"
  [[ -n $cpid ]] || exit 1
  if is-os mac; then
    pstree -p $cpid | grep -q ' sshd:\?\($\| \)'
  else
    pstree -A -s $cpid | grep -q -e '---sshd\(-session\)---'
  fi && { $printPid && printf "%d" "$(ps -o ppid= $cpid)"; exit 0; }
  exit 1;; # }}}
layout) # {{{
  toChange= layoutV="$(tmux show-window-options -v '@layout' 2>/dev/null)" swap=false
  while [[ ! -z $1 ]]; do # {{{
    case $1 in
    --swap | -s) swap=true;;
    *) toChange="$1";;
    esac
    shift
  done # }}}
  if [[ -z $toChange ]]; then
    [[ ! -z "$layoutV" ]] && toChange='orig' || toChange="main-horizontal"
  fi
  case $toChange in # {{{
  o | orig) [[ ! -z $layoutV ]] && tmux select-layout "$layoutV" \; set-window-option -u '@layout';;
  s | save) tmux set-window-option '@layout' "$(tmux display-message -pF '#{window_layout}')";;
  *) [[ -z $layoutV ]] && tmux set-window-option '@layout' "$(tmux display-message -pF '#{window_layout}')";;&
  n | next) tmux next-layout;;
  p | prev) tmux previous-layout;;
  h)        toChange='main-horizontal';;&
  v)        toChange='main-vertical';;&
  *)        tmux select-layout "$toChange"; $swap && tmux swap-pane -t .1 \; select-pane -t .1;;
  esac;; # }}} # }}}
l-edit) # {{{
  while [[ ! -z $1 ]]; do # {{{
    case $1 in
    .) lFile="./.layout";;
    --file) # {{{
      lFile="$2"; shift
      case $lFile in
      l)            lFile="$layouts_path/l.layout";;
      predefined)   lFile="$layouts_path/predefined.layout";;
      windows.save) lFile="$TMUX_SESSION_PATH/$lFile";;
      */*)          ;;
      -)            ;;
      *)            lFile="$layouts_path/$lFile";;
      esac;; # }}}
    esac; shift
  done # }}}
  [[ ! -e $lFile && $lFile != "-" ]] && echo "Layout file does not exist" && exit 1
  if [[  $lFile == "-" ]]; then
    cat - | vim --fast
  else
    vim --fast "$lFile"
  fi;; # }}}
l-dump | l-restore) # {{{
  session= wName= all=false firstMatch=true entry= lOrig= l= e= all_all=false entries= file= paths= do_cd= real_paths= verbose=false match= ignoreBackup=false allowDisabled=false
  dst= wId= wNo= setPane1=false setCdAll=false
  lFile=
  read session wNo wName wId lOrig <<<$(tmux display-message -t $TMUX_PANE -pF '#S #I #S:#W #{window_id} #{window_layout}')
  entry="${wName//[\/]/-}"
  [[ -z $1 && -e "./.layout" ]] && lFile="./.layout"
  [[ ! -e "$layouts_path" ]] && mkdir -p "$layouts_path"
  while [[ ! -z $1 ]]; do # {{{
    case $1 in
    .) lFile="./.layout"; real_paths=true;;
    -) lFile="$layouts_path/l.layout";;
    --check) # {{{
      lFile="${2:-.}/.layout"
      [[ -e "$lFile" ]] || exit 1
      if [[ ! -z 3 ]]; then
        grep -q -i "$3 " "$lFile" || exit 2
      fi
      exit 0;; # }}}
    --file) # {{{
      lFile="$2"; shift
      case $lFile in
      l)            lFile="$layouts_path/l.layout";;
      predefined)   lFile="$layouts_path/predefined.layout";;
      windows.save) lFile="$TMUX_SESSION_PATH/$lFile";;
      */*)          ;;
      -)            ;;
      *)            lFile="$layouts_path/$lFile";;
      esac;; # }}}
    -v) # {{{
      verbose=true;; # }}}
    --ignore-backup) # {{{
      ignoreBackup=true;; # }}}
    *) # {{{
      case $utils in
      l-dump) # {{{
        case $1 in
        --all)      all=true;;
        --paths)    real_paths=true;;
        --no-paths) real_paths=false;;
        -d | --default | -w) # {{{
          [[ -z $lFile ]] && lFile="./.layout"
          case $1 in
          -d | --default)  entry="default";;
          -w)              entry="$wName";;
          esac
          silent=true; real_paths=true; ignoreBackup=true;; # }}}
        *) entry="$1"; [[ -z $real_paths ]] && real_paths=false;;
        esac;; # }}}
      l-restore) # {{{
        case $1 in
        --all)     all=true;;
        --all-all) all_all=true;;
        --cd)      do_cd='auto';;
        --acd)     do_cd='auto';;
        --mcd)     do_cd=true;;
        --no-cd)   do_cd=false;;
        --choose)  firstMatch=false;;
        --add-disabled) allowDisabled=true;;
        --dst)     dst="$2"; shift;;
        --match)   match="$2"; shift;;
        --set-pane-1) setPane1=true;;
        --no-pane-1)  setPane1=false;;
        --set-cd-all) setCdAll=true;;
        -d | --default | -w | -wd) # {{{
          [[ -z $lFile ]] && lFile="./.layout"
          [[ -e "$lFile" ]] || exit 1
          case $1 in
          -d | --default)  entry="default";;
          -w)              entry="$wName";;
          -wd)             entry="$wName defalt";;
          esac
          silent=true; real_paths=true;; # }}}
        *) [[ $entry == 'default' ]] && entry="$@ $entry" || entry="$@"; shift $#;;
        esac # }}}
      esac;; # }}}
    esac
    shift
  done # }}}
  case $utils in # {{{
  l-dump) # {{{
    [[ -z $real_paths ]] && real_paths=true
    [[ ! -t 1 ]] && lFile="/dev/stdout"
    [[ "$lFile" == '-' ]] && lFile='/dev/stdout'
    ;; # }}}
  l-restore) # {{{
    [[ -z $do_cd ]] && do_cd='auto'
    [[ ! -t 0 ]] && lFile="/dev/stdin"
    [[ "$lFile" == '-' ]] && lFile='/dev/stdin'
    [[ -z $dst ]] && dst=$session:$wNo
    ;; # }}}
  esac;;& # }}} # }}}
l-dump) # {{{
  [[ -z $lFile && -e './.layout' ]] && lFile="./.layout"
  [[ -z $lFile ]] && lFile="$layouts_path/l.layout"
  declare -A pathMap=( [$HOME]="~" )
  for i in $TMUX_TM_PATH_MAP; do
    pathMap[${i%%:*}]="${i#*:}"
  done
  if $all; then # {{{
    lFileOld="${lFile%.layout}.backup-$(date +"$DATE_FMT").layout" wId=
    [[ -e "$lFile" ]] && mv "$lFile" "$lFileOld"
    echo -e "# vim ft=conf\n" >"$lFile"
    [[ -e $lFileOld ]] && { awk '!/^#/ && /^[^:]* /' "$lFileOld"; echo ""; } >>"$lFile"
    tmux list-windows -a -F '#S:#W #S:#I #{window_layout}' | while read wName wId layout; do
      echo "$wName $layout # $(getPanesPaths $wId)" >>"$lFile"
    done # }}}
  else # {{{
    if [[ "$lFile" != '/dev/stdout' ]]; then # {{{
      if [[ -e "$lFile" ]]; then # {{{
        if $ignoreBackup; then
          sed -i "/^$entry /d" "$lFile"
        else
          sed -i "s/^$entry /# $(date +"$DATE2_FMT") \0/" "$lFile"
        fi
      else
        echo -e "# vim ft=conf\n" >"$lFile"
      fi # }}}
    fi # }}}
    if $real_paths; then # {{{
      echo "$entry $lOrig # $(getPanesPaths $wId)" >>"$lFile" # }}}
    else # {{{
      echo "$entry $lOrig # $( \
        tmux list-panes -t "$wId" -F '-' \
        | tr '\n' ':' \
        | sed -e 's/:$//' \
        )" >>"$lFile"
    fi # }}}
  fi;; # }}} # }}}
l-restore) # {{{
  newName=
  if [[ ( -z $lFile && -e './.layout' ) || ( -e $lFile && $lFile =~ (\./)?\.layout$ )  ]]; then
    lFile="./.layout"
    (( $(wc -l <$lFile) == 1 )) && entry="$(awk '{print $1}' $lFile)" && newName="${entry#*:}"
  fi
  [[ -z $lFile ]] && lFile="$layouts_path/l.layout"
  if [[ "$lFile" != "/dev/stdin" ]]; then
    [[ ! -e "$lFile" ]] && die "Layout file [$lFile] not exist"
    if $all_all; then # {{{
      file="$(sed -e '/^#/d' -e 's/\s\s\+/ /g' "$lFile" | sort -k1,1)"
      tmux list-windows -a -F '#S:#W #{window_layout}' | while read entry lOrig; do
        if [[ -z $match ]]; then
          entries="$entry ${entry%%:*}:\\* ${entry%%:*}"
        else
          entries="$match-$entry"
        fi
        for e in $entries; do
          e="$(echo -e "$file" | grep "^$e ")"
          [[ -z "$e" ]] && continue
          read l paths <<<$(echo -e "$e" | head -n1 | cut -d' ' -f2,4-)
          [[ -z "$l" ]] && continue
          [[ "$l" != "$lOrig" ]] || break
          tmux select-layout -t "$entry" "$l" >/dev/null 2>&1 && $verbose && echo "lOrig_$entry=\"$lOrig\" # $e"
          break
        done
      done
      exit 0 # }}}
    elif $all; then # {{{
      entry="$(sed -e '/^#/d' -e '/^\s*$/d' -e 's/\s\s\+/ /g' -e 's/ .* # / # /' "$lFile" | sort -k1,1 | fzf -1 -0 | cut -d' ' -f1)"
      read l paths <<<$(sed -n -e '/^'"$entry"' /p' "$lFile" | head -n1 | cut -d' ' -f2,4-) # }}}
    else # {{{
      out= e_out=
      if [[ "$entry" == "$wName" ]]; then
        entries="$entry default $session:\\* $session@.* $session $(awk '!/^#/ && /^[^:]* / {print $1}' "$lFile")"
      else
        [[ -z "$entry" ]] && entry="$wName"
        entries="$entry default"
      fi
      # out="$(sed -n -e '/^# \([0-9]\+\) \('"${entry//\//\\/}"'\) \(.*\)/s/^# \([0-9]\+\) \('"${entry//\//\\/}"'\) \(.*\)/\2@\1 \3/p' "$lFile")"
      [[ ! -z $out ]] && out+="\n"
      for e in $entries; do
        e_out="$(grep -i "$e " "$lFile")"
        [[ -z "$e_out" ]] && continue
        [[ -z $(echo -e "$e_out" | grep -v "^#") ]] && $allowDisabled && e_out="$(echo -e "$e_out" | sed 's/^# *//')"
        if $firstMatch; then
          out+="$(echo "$e_out" | grep -v "^#")\n"
        else
          out+="$e_out\n"
        fi
        [[ $entry == *' '* ]] && break
      done
      [[ -z "$out" && "$entries" == 'default' ]] && out="$(grep -i "$wName " "$lFile")"
      out="$(echo -e "$out" | sed -e 's/\s\s\+/ /g')"
      if $firstMatch; then
        _out="$(echo -e "$out" | grep "^$entry " | tail -n1)"
        [[ ! -z $_out ]] || _out="$(echo -e "$out" | sed -e '/^#/d' | tail -n1)"
        [[ ! -z $_out ]] && out="$_out" || { echoe $verbose "cannot find entry"; out=""; }
      fi
      entry="$(echo -e "$out" | sed -e '/^#/d' -e '/^\s*$/d' -e 's/ .* # / # /' | sort -k1,1 -u | fzf -1 -0 | cut -d' ' -f1)"
      [[ "$entry" =~ ^(.*)@([0-9]+)$ ]] && entry="# ${BASH_REMATCH[2]} ${BASH_REMATCH[1]}"
      read l paths <<<$(echo -e "$out" | sed -n -e '/^#/d' -e '/^ /d' -e '/^'"$entry"' /p' | head -n1 | cut -d' ' -f2,4-)
    fi # }}}
  else
    read l paths <<<$(sed -n -e 's/\s\s\+/ /g' -e '/.* # .*/s|\(.* \)\{0,1\}\(.*\) # \(.*\)|\2 \3|p;t;' -e 's|\(.* \)\{0,1\}\(.*\)|\2|p')
  fi
  [[ -z "$l" ]] && die "No layout found (entries: $entries)"
  err=0
  wId="$(tmux list-windows -F '#{window_id} - #W' | awk '/ - '"${wName//./\\.}"'$/ {print $1}')"
  [[ ! -z $newName ]] && tmux rename-window -t $wId "$($SCRIPT_PATH/bin/tmux/tm.sh uniq-name "$newName")"
  if [[ ! -z $paths ]]; then # {{{
    currentPane=
    while read paneId paneActive; do
      (( paneActive )) && { currentPane=$paneId; continue; }
      tmux kill-pane -t $paneId
    done < <(tmux list-panes -t "$dst" -F '#{pane_id} #{pane_active}')
    pDiff= pNow="$(tmux list-panes -t "$dst" -F '#{pane_current_path}' | tr '\n' ' ' | sed -e "s|$HOME|~|g" -e 's/\s\+$//' -e 's/ \+/:/g')" i=
    IFS=':' read -a pNow  <<<"$pNow"
    IFS=':' read -a paths <<<"$paths"
    if [[ $err != 0 || ${#paths[*]} != ${#pNow[*]} ]]; then # {{{
      if [[ $do_cd == 'auto' ]]; then # {{{
        pd=$((${#paths[*]} - ${#pNow[*]}))
        if (( pd > 0 )); then
          for ((i=0; i<pd; ++i)); do
            tmux split-window -t $dst -l 3 -d
            sleep 0.01
          done
        fi # }}}
      else
        echoe !$silent "Different number of panes (${#paths[*]} vs ${#pNow[*]})"
      fi # }}}
    fi # }}}
    for i in ${!paths[*]}; do # {{{
      [[ ${paths[i]} == ${pNow[i]} || ${paths[i]} == '-' ]] && continue
      if [[ $do_cd == 'true' || $do_cd == 'auto' ]]; then
        if (( i < ${#pNow[*]} )) || [[ $do_cd == 'auto' ]]; then
          paneNo=$((i+1))
          panePids="$(pstree $(tmux display-message -t ".$paneNo" -pF '#{pane_pid}') | wc -l | xargs)"
          if (( panePids > 1 )); then
            if [[ $(tmux display-message -t ".$paneNo" -pF '#{pane_id}') != $currentPane ]]; then
              echo "something is running in .$paneNo, skipping cd into '${paths[i]}'"
              continue
            fi
          fi
          paths[i]="${paths[i]/\~/$HOME}"
          if $setCdAll || ( $setPane1 && (( paneNo == 1 )) ); then
            if [[ -e ${paths[i]} ]]; then
              tmux send-keys -t "$dst.$paneNo" " cd \"${paths[i]}\"; env-snapshot sync; clear" "Enter"
            else
              echoe "pane[$paneNo]: not found: '${paths[i]}'"
              tmux send-keys -t "$dst.$paneNo" " env-snapshot sync; clear" "Enter"
            fi
          else
            echoe $verbose "pane[$paneNo]: skipping cd to '${paths[i]}'"
          fi
        fi
      else
        pDiff+="  $((i+1)): ${paths[i]}\n"
      fi
    done # }}}
    if [[ $do_cd == 'false' && ! -z $pDiff ]] && $verbose; then # {{{
      echo -en "Paths:\n$pDiff"
    fi # }}}
  fi # }}}
  [[ "$l" != "$lOrig" ]] && { tmux select-layout -t $dst "$l" >/dev/null 2>&1; err=$?; }
  tmux select-pane -t $(tmux display-message -t $dst -pF '#S:#I').1
  [[ $err == 0 && "${l#*,}" != "${lOrig#*,}" ]] && $verbose && echo "lOrig=\"$lOrig\""
  exit $err;; # }}}
monitors) # {{{
  if [[ -n $TMUX_SB_WORKER && -x $TMUX_SB_WORKER ]]; then # {{{
    pgrep -f "$(basename "$TMUX_SB_WORKER")" >/dev/null 2>&1 || $TMUX_SB_WORKER --tmux
  fi # }}}
  if [[ -n $REMINDER_MONITOR_CMD && -x $REMINDER_MONITOR_CMD ]]; then # {{{
    pgrep -f "$(basename "$REMINDER_MONITOR_CMD")" >/dev/null 2>&1 || $REMINDER_MONITOR_CMD monitor --tmux
  fi;; # }}} # }}}
pane) # {{{
  [[ -z $1 || -z $2 ]] && exit 1
  p= i=
  case $1 in
  \?\?) p=$(tmux list-panes -a      -F '#S:#I.#P #T' | grep -P "^.*:\d+\.\d+ $2$" | head -n1 | awk '{print $1}');;
  \?)   p=$(tmux list-panes -s      -F '#S:#I.#P #T' | grep -P "^.*:\d+\.\d+ $2$" | head -n1 | awk '{print $1}');;
  *)    p=$(tmux list-panes -t "$1" -F '#S:#I.#P #T' | grep -P "^.*:\d+\.\d+ $2$" | head -n1 | awk '{print $1}');;
  esac
  [[ -z $p ]] && exit 1
  shift 2
  [[ -z $1 ]] && echo "$p" && exit 0
  for i; do
    [[ $i == '-' || ${i,,} == 'nl' ]] && i=""
    tmux send-keys -t $p "$(echo -e "${i//\\n/}")"
  done;; # }}}
pane+pid) # {{{
  silent=true
  while [[ -n $1 ]]; do # {{{
    case $1 in
    -v) silent=false;;
    *) break;;
    esac; shift
  done # }}}
  pane=$1 pid= pidPane= paneId=
  read paneId pidPane < <(tmux display-message -t "$pane" -pF '#{pane_id} #{pane_pid}')
  while true; do # {{{
    [[ -n $pidPane ]] || die -s=$silent "cannot get pid for '$pane'"
    if is-os mac; then
      pid="$(pgrep -P $pidPane | head -n1)"
    else
      pid="$(ps -g $pidPane -o "pid=" | sed -n 2p)"
    fi
    [[ -n $pid ]] || die -s=$silent "cannot get child process of $pidPane in '$pane'"
    break
  done # }}}
  echo "$paneId $pid"
  [[ -n $pid ]] || exit 1;; # }}}
pane-sig-f) # {{{
  init=false
  while [[ -n $1 ]]; do # {{{
    case $1 in
    --init) init=true;;
    *) break;;
    esac; shift
  done # }}}
  paneId="${1:-$TMUX_PANE}"
  paneId=$(tmux display-message -t "$paneId" -pF '#{pane_id}')
  [[ -n $paneId ]] || exit 1
  tmuxNotifF="$TMPDIR/tmux-wait-${paneId#%}"
  $init && echo -n '' >"$tmuxNotifF"
  echo "$tmuxNotifF";; # }}}
path) # {{{
  [[ -n $TMUX ]] || exit 1
  [[ -d $var ]] || exit 1
  tmux set -q @tmux_path "${1:-$PWD}";; # }}}
pids) # {{{
  pane= tmuxParams= paneId="#P" full=false sortParams="-k2,2n" isStdout=true
  [[ -t 1 ]] || isStdout=false
  while [[ ! -z $1 ]]; do
    case $1 in
    -f) full=true;;
    -a) tmuxParams="-a"; sortParams="-k2,2"; paneId="#S:#I.#P";;
    -s) tmuxParams="-s"; sortParams="-k2,2"; paneId="#I.#P";;
    +fzf) isStdout=true;;
    esac; shift
  done
  fzf_prev() {
    p="$1"
    if is-os mac; then
      pstree $p
    else
      pstree -aUTp $p
    fi \
    | { if which grcat >/dev/null 2>&1; then grcat conf.ps; else /bin/cat -; fi }
  }
  export -f fzf_prev
  pane=$(
    i= pPid= pId= pTitle= pTty= pPath= pidInfo=
    tmux list-panes $tmuxParams -F 'pPid="#{pane_pid}"; pId="'"$paneId"'"; pTitle="#{=15:pane_title}"; pTty="#{s|/dev/||:pane_tty}"; pPath="#{pane_current_path}"' \
    | while read i; do
        eval $i
        pidInfo=
        if is-os mac; then
          lPid=$(pgrep -P $pPid | tr '\n' ',')
          [[ -n $lPid ]] && read lPid pidInfo < <(ps -p $lPid -o "pid=,command=" 2>/dev/null | sed -n 1p)
        else
          read lPid pidInfo < <(ps -g $pPid -o "pid=,cmd=" | sed -n 2p)
        fi
        if [[ ! -z $pidInfo ]]; then
          if ! $full; then
            pidInfo="${pidInfo#bash }"
            [[ $pidInfo =~ ^[^\ ]+/(.*) ]] && pidInfo="${BASH_REMATCH[1]}"
            pPid=$lPid
          else
            pidInfo="$pidInfo@$lPid"
          fi
        fi
        [[ -n $pidInfo ]] || pidInfo="-"
        if ! $full; then
          printf "%d; %s; %s; %s\n" "$pPid" "$pId" "$pidInfo" "$pPath"
        else
          printf "%d; %s; %s; %s; %s; %s\n" "$pPid" "$pId" "$pidInfo" "$pTitle" "$pTty" "$pPath"
        fi
      done \
    | sort $sortParams \
    | sed -e 's|'"$HOME"'|~|g' \
    | column -t -s ";" \
    | if $isStdout; then
        if is-installed -w grcat; then grcat conf.ps; else cat -; fi \
        | fzf --ansi --prompt "> " --preview 'fzf_prev {1}' --preview-window=hidden;
      else
        cat -;
      fi
  )
  $isStdout || { echo "$pane"; exit; }
  [[ $? != 0 || -z $pane ]] && exit 0
  if ! $full; then
    echo "$pane" | awk '{print $1}' | tr '\n' ' '
  else
    tmp= pPid= pidInfo=
    echo "$pane" | while read pPid tmp pidInfo tmp; do
      [[ $pidInfo == *@* ]] && pPid=${pidInfo##*@}
      echo "$pPid"
    done | tr '\n' ' '
  fi;; # }}}
session) # {{{
  dst="$TMUX_SESSION_PATH/windows.save"
  name=$(tmux display-message -pF '#S:#W')
  case $1 in
  -s | --save) # {{{
    $ENV_SCRIPTS/file-tools/update-file.sh $dst --update-line "^$name " "$($0 l-dump --file -)";; # }}}
  -d | --delete) # {{{
    $ENV_SCRIPTS/file-tools/update-file.sh $dst --remove-line "^$name ";; # }}}
  -e | --edit) # {{{
    vim $dst;; # }}}
  -r | --restore) # {{{
    shift
    last=${@: -1}
    if [[ ! -z $@ && $last != -* ]]; then
      tmux rename-window -t $TMUX_PANE "$($SCRIPT_PATH/bin/tmux/tm.sh uniq-name "$last")"
    fi
    name="$(tmux display-message -t $TMUX_PANE -pF '#W')"
    [[ -e "./.layout" ]] && grep -q "^$name:" ./.layout && dst="./.layout"
    $0 l-restore --file $dst --set-cd-all --add-disabled "$@";; # }}}
  esac;; # }}}
switch) # {{{
  getCurrent=false dstId=
  while [[ ! -z $1 ]]; do
    case $1 in
    --get) getCurrent=true;;
    *)     dstId="$1"; break
    esac; shift
  done
  [[ ! -z $dstId ]] || exit 1
  currS= currW= currP= currId=
  if $getCurrent; then
    currTty=$(tty)
    if [[ $currTty == /dev/* ]]; then
      currId=$(tmux list-panes -a -F '#{pane_tty} #{pane_id}' | awk '/^'"${currTty//\//\\/}"' / {print $2}')
    else
      currS=$(tmux display-message -pF '#{client_session}')
      currW=$(tmux display-message -t $currS -pF '#{active_window_index}')
      currP=$(tmux list-panes -t $currS:$curW -F '#{pane_active} #P' | awk '/^1 / {print $2}')
      currId=$(tmux list-panes -a -F '#S:#I.#P: :: #{pane_id}' | sed -n '/^'"$currS:$currW.$currP"':/s/.* :: //p')
    fi
    echo "$currId"
  fi
  case $dstId in
  %*) ;;
  *)  dstId="$(tmux list-panes -a -F '#S:#I.#P :: #{pane_id}' | sed -n '/^'"$dstId"' ::  /s/.*:: //p' | head -n1)"
  esac
  [[ ! -z $dstId ]] && tmux switch-client -t "$dstId";; # }}}
uniq-name) # {{{
  title="$1"; shift
  windows="${@:-$(tmux list-windows -F '#W')}"
  curWindow="$(tmux display-message -pF '#W')"
  while true; do
    echo -e "$windows" | grep -q "^${title//\./\\.}$" || break
    [[ $title == $curWindow ]] && break
    if [[ $title =~ (.*)\.([0-9]+)$ ]]; then
      title="${BASH_REMATCH[1]}.$((${BASH_REMATCH[2]}+1))"
    else
      title="$title.1"
    fi
  done
  echo "$title";; # }}}
esac
