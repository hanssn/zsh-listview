# -*- mode: zsh; sh-indentation: 2; indent-tabs-mode: nil -*-
# zsh-listview: PSReadLine ListView-style inline history suggestions for Zsh
# Zero dependencies. Pure native ZLE. Simple & Linear.

autoload -Uz add-zle-hook-widget

# User configurable options with sensible defaults
: ${ZSH_LISTVIEW_PAGE_SIZE:=4}
: ${ZSH_LISTVIEW_MAX_SEARCH:=1000}
: ${ZSH_LISTVIEW_MIN_CHARS:=2}
: ${ZSH_LISTVIEW_POINTER:="> "}
: ${ZSH_LISTVIEW_INDENT:="  "}
: ${ZSH_LISTVIEW_STYLE_ITEM:="fg=244"}
: ${ZSH_LISTVIEW_STYLE_SELECTED:="fg=cyan,bold"}
: ${ZSH_LISTVIEW_STYLE_MATCH:="fg=yellow,bold"}

typeset -ga _zsh_listview_items
typeset -ga _zsh_listview_raw_items
typeset -gA _zsh_listview_deleted
typeset -gi _zsh_listview_idx=0
typeset -g _zsh_listview_orig_buf=""
typeset -g _zsh_listview_last_buf=""
typeset -gi _zsh_listview_active=0

_zsh_listview_clear_hl() {
  region_highlight=( ${region_highlight:#*memo=zsh-listview} )
}

_zsh_listview_render() {
  _zsh_listview_clear_hl

  local count=${#_zsh_listview_items}
  if (( count == 0 )); then
    POSTDISPLAY=""
    return
  fi

  local page_size=$ZSH_LISTVIEW_PAGE_SIZE
  local sel=${_zsh_listview_idx:-1}
  (( sel == 0 )) && sel=1

  # Sliding window: 4 items per page
  local start_idx=$(( ((sel - 1) / page_size) * page_size + 1 ))
  local end_idx=$(( start_idx + page_size - 1 ))
  (( end_idx > count )) && end_idx=$count

  local max_w=$(( COLUMNS - 4 ))
  (( max_w < 10 )) && max_w=80

  local needle="${_zsh_listview_orig_buf//$'\n'/ \\n }"
  local needle_pat="${(b)needle}"
  local out="" item prefix_str line_txt row_style match_prefix
  local -i i base=$#BUFFER pos=0 line_start line_end match_start match_end
  for (( i=start_idx; i<=end_idx; i++ )); do
    item="${_zsh_listview_items[i]}"
    (( ${#item} > max_w )) && item="${item[1,max_w-1]}…"
    if (( i == _zsh_listview_idx )); then
      prefix_str="$ZSH_LISTVIEW_POINTER"
      row_style="$ZSH_LISTVIEW_STYLE_SELECTED"
    else
      prefix_str="$ZSH_LISTVIEW_INDENT"
      row_style="$ZSH_LISTVIEW_STYLE_ITEM"
    fi
    line_txt="${prefix_str}${item}"
    out+=$'\n'"$line_txt"

    line_start=$(( base + pos + 1 ))
    line_end=$(( line_start + ${#line_txt} ))
    if [[ -n "$row_style" ]]; then
      region_highlight+=("${line_start} ${line_end} ${row_style} memo=zsh-listview")
    fi

    if [[ -n "$needle" && -n "$ZSH_LISTVIEW_STYLE_MATCH" && "$item" == *${~needle_pat}* ]]; then
      match_prefix="${item%%${~needle_pat}*}"
      match_start=$(( line_start + ${#prefix_str} + ${#match_prefix} ))
      match_end=$(( match_start + ${#needle} ))
      region_highlight+=("${match_start} ${match_end} ${ZSH_LISTVIEW_STYLE_MATCH} memo=zsh-listview")
    fi

    pos=$(( pos + 1 + ${#line_txt} ))
  done

  POSTDISPLAY="$out"
}

_zsh_listview_reset() {
  _zsh_listview_clear_hl
  POSTDISPLAY=""
  _zsh_listview_items=()
  _zsh_listview_raw_items=()
  _zsh_listview_idx=0
  _zsh_listview_active=0
  _zsh_listview_orig_buf=""
  _zsh_listview_last_buf=""
}

_zsh_listview_update() {
  # Jangan scan ulang saat user sedang memilih item dari list
  (( _zsh_listview_active )) && return

  # Skip jika buffer belum berubah
  [[ "$BUFFER" == "$_zsh_listview_last_buf" ]] && return
  _zsh_listview_last_buf="$BUFFER"

  _zsh_listview_clear_hl
  POSTDISPLAY=""
  _zsh_listview_items=()
  _zsh_listview_raw_items=()
  _zsh_listview_idx=0
  _zsh_listview_orig_buf="$BUFFER"

  [[ ${#BUFFER} -lt $ZSH_LISTVIEW_MIN_CHARS ]] && return

  local prefix_pat="${(b)BUFFER}*"
  local sub_pat="*${(b)BUFFER}*"
  local -a prefix_matched sub_matched
  # (Mao) puts newest history entries first (keys ordered descending)
  prefix_matched=( ${(Mao)history:#$~prefix_pat} )
  sub_matched=( ${(Mao)history:#$~sub_pat} )

  typeset -A seen
  local line clean_line
  local -i scanned=0 max_scan=$ZSH_LISTVIEW_MAX_SEARCH

  # Iterate forward: prefix matches first, then substring matches (newest history first)
  for line in "${prefix_matched[@]}" "${sub_matched[@]}"; do
    [[ "$line" == "$BUFFER" ]] && continue
    [[ -n "${_zsh_listview_deleted[$line]}" ]] && continue

    clean_line="${line//$'\n'/ \\n }"
    if [[ -z "${seen[$clean_line]}" ]]; then
      seen[$clean_line]=1
      _zsh_listview_items+=("$clean_line")
      _zsh_listview_raw_items+=("$line")
      (( ++scanned >= max_scan )) && break
    fi
  done

  _zsh_listview_render
}

_zsh_listview_down() {
  if [[ ${#_zsh_listview_items} -gt 0 ]]; then
    _zsh_listview_active=1
    if (( _zsh_listview_idx < ${#_zsh_listview_items} )); then
      (( _zsh_listview_idx++ ))
      BUFFER="${_zsh_listview_items[_zsh_listview_idx]}"
      CURSOR=$#BUFFER
      _zsh_listview_render
    fi
  else
    zle down-line-or-history
  fi
}

_zsh_listview_up() {
  if [[ ${#_zsh_listview_items} -gt 0 && _zsh_listview_idx -gt 0 ]]; then
    (( _zsh_listview_idx-- ))
    if (( _zsh_listview_idx == 0 )); then
      _zsh_listview_active=0
      BUFFER="$_zsh_listview_orig_buf"
    else
      _zsh_listview_active=1
      BUFFER="${_zsh_listview_items[_zsh_listview_idx]}"
    fi
    CURSOR=$#BUFFER
    _zsh_listview_render
  else
    zle up-line-or-history
  fi
}

_zsh_listview_escape() {
  if (( _zsh_listview_active || ${#_zsh_listview_items} > 0 )); then
    if [[ -n "$_zsh_listview_orig_buf" ]]; then
      BUFFER="$_zsh_listview_orig_buf"
      CURSOR=$#BUFFER
    fi
    _zsh_listview_reset
  else
    zle send-break
  fi
}

_zsh_listview_clear() {
  _zsh_listview_reset
  zle clear-screen
}

_zsh_listview_delete_selected() {
  (( _zsh_listview_active && _zsh_listview_idx > 0 )) || return 1

  local raw_target="${_zsh_listview_raw_items[_zsh_listview_idx]}"
  _zsh_listview_deleted[$raw_target]=1
  if [[ -n "$HISTFILE" && -f "$HISTFILE" ]]; then
    fc -R "$HISTFILE" 2>/dev/null
    local pat="${(b)raw_target}"
    local HISTORY_IGNORE="${HISTORY_IGNORE:+($HISTORY_IGNORE)|}${pat}"
    fc -W "$HISTFILE" 2>/dev/null
    local -i old_hs=$HISTSIZE
    HISTSIZE=0
    HISTSIZE=$old_hs
    fc -R "$HISTFILE" 2>/dev/null
  fi

  _zsh_listview_items[_zsh_listview_idx]=()
  _zsh_listview_raw_items[_zsh_listview_idx]=()

  if (( ${#_zsh_listview_items} == 0 )); then
    BUFFER="$_zsh_listview_orig_buf"
    CURSOR=$#BUFFER
    _zsh_listview_reset
  else
    (( _zsh_listview_idx > ${#_zsh_listview_items} )) && _zsh_listview_idx=${#_zsh_listview_items}
    BUFFER="${_zsh_listview_items[_zsh_listview_idx]}"
    CURSOR=$#BUFFER
    _zsh_listview_render
  fi
}

_zsh_listview_delete() {
  if (( _zsh_listview_active && _zsh_listview_idx > 0 && CURSOR == $#BUFFER )); then
    _zsh_listview_delete_selected
  else
    zle delete-char
  fi
}

_zsh_listview_delete_force() {
  if (( _zsh_listview_active && _zsh_listview_idx > 0 )); then
    _zsh_listview_delete_selected
  elif [[ "$KEYS" != $'\x18\x04' ]]; then
    zle delete-char
  fi
}

zle -N _zsh_listview_down
zle -N _zsh_listview_up
zle -N _zsh_listview_escape
zle -N _zsh_listview_clear
zle -N _zsh_listview_delete
zle -N _zsh_listview_delete_force

# Keybindings: Arrow Down / Arrow Up / Ctrl+L / Escape / Delete history
bindkey '^[[B'   _zsh_listview_down
bindkey '^[OB'   _zsh_listview_down
bindkey '^[[A'   _zsh_listview_up
bindkey '^[OA'   _zsh_listview_up
bindkey '^L'     _zsh_listview_clear
bindkey '^[ '    _zsh_listview_escape
bindkey '^[[3~'  _zsh_listview_delete
bindkey '^[[3;2~' _zsh_listview_delete_force
bindkey '^[[3;5~' _zsh_listview_delete_force
bindkey '^[3;5~'  _zsh_listview_delete_force
bindkey '^X^D'    _zsh_listview_delete_force

add-zle-hook-widget line-pre-redraw _zsh_listview_update
add-zle-hook-widget line-finish     _zsh_listview_reset
add-zle-hook-widget line-init       _zsh_listview_reset
