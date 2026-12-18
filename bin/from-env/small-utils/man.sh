#!/usr/bin/env bash
# vim: fdl=0

if [[ ! -t 1 ]]; then # {{{
  man "$@"
  exit
fi # }}}

bat-pipe() { # {{{
  if $BAT_INSTALLED; then
    $BAT_PRG $batLang -p --theme "$BAT_THEM2"
  else
    less
  fi
} # }}}

batLang="-l man" fallback=false
[[ -n $GROFF_NO_SGR ]] || fallback=true
${MAN_USE_BAT:-true} || batLang=

args=( "$@" )
section=
while [[ -n $1 ]]; do
  case $1 in
  [0-9]) section="$1";;
  -s)  section="$2"; shift;;
  -s*) section="${1#-s}";;
  -*)  man "${args[@]}"; exit 0;;
  *) break;;
  esac; shift
done
list="$@" loop=false
manP=()
[[ -n $section ]] && manP+=( -s$section )

if [[ -z $list ]]; then # {{{
  if [[ ! -t 0 ]]; then
    cat - | bat-pipe
    exit 0
  fi
  loop=true
fi # }}}

while true; do
  if $loop; then
    list="$(man -k . \
      | { [[ -z $section ]] && cat || grep " ($section) "; } \
      | sort -k2,2 -k1,1 \
      | fzf \
          --prompt 'man> ' \
          --no-sort \
          --preview="echo {1,2} | sed 's/^\([^ ]\+\) *(\([^)]\+\)).*/-S \2 \1/' | xargs man" \
      | sed 's/^\([^ ]\+\) *(\([^)]\+\)).*/-S \2 \1/')"
    [[ -z $list ]] && exit 0
  fi
  echo "$list" | while read -r l; do
    hasMan=false
    if [[ -n "$(man "${manP[@]}" -w $l 2>/dev/null)" ]]; then
      if ! $fallback; then
        man "${manP[@]}" $l
        continue
      fi
      hasMan=true
    fi
    if $hasMan; then
      man "${manP[@]}" $l
    elif is-installed $l; then
      $l --help 2>&1
    fi \
    | bat-pipe
  done
  $loop || break
done
exit 0
