# -*- mode: sh; sh-indentation: 4; indent-tabs-mode: nil; sh-basic-offset: 4; -*-
# Copyright (c) 2018 Sebastian Gniazdowski
#
# Highlight options and leave local and remote paths to the main highlighter.
(( next_word = 2 | 8192 ))
[[ "$__arg_type" = 3 ]] && return 2
if (( $1 )); then
    FAST_HIGHLIGHT[chroma-scp-options]=1
    FAST_HIGHLIGHT[chroma-scp-option-value]=0
    return 1
fi
(( in_redirection > 0 || this_word & 128 )) && return 1
(( FAST_HIGHLIGHT[chroma-scp-options] )) || return 1
if (( FAST_HIGHLIGHT[chroma-scp-option-value] )); then
    FAST_HIGHLIGHT[chroma-scp-option-value]=0
    return 1
fi
case "$2" in
    (--) FAST_HIGHLIGHT[chroma-scp-options]=0 ;;
    (-c|-D|-F|-i|-J|-l|-o|-P|-S|-X) FAST_HIGHLIGHT[chroma-scp-option-value]=1 ;;
esac
[[ "$2" = -* ]] || return 1

local __style=${FAST_THEME_NAME}single-hyphen-option
[[ "$2" = --* ]] && __style=${FAST_THEME_NAME}double-hyphen-option
(( __start=$3-${#PREBUFFER}, __end=$4-${#PREBUFFER}, __start >= 0 )) && \
    reply+=("$__start $__end ${FAST_HIGHLIGHT_STYLES[$__style]}")
(( this_word = next_word ))
_start_pos=$_end_pos
return 0
