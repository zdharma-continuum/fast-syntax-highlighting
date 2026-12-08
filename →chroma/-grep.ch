# -*- mode: sh; sh-indentation: 4; indent-tabs-mode: nil; sh-basic-offset: 4; -*-
# Copyright (c) 2018 Sebastian Gniazdowski
#
# $1 - 0 or 1, denoting if it's first call to the chroma, or following one
#
# $2 - the current token, also accessible by $__arg from the above scope -
#      basically a private copy of $__arg; the token can be eg.: "grep"
#
# $3 - a private copy of $_start_pos, i.e. the position of the token in the
#      command line buffer, used to add region_highlight entry (see man),
#      because Zsh colorizes by *ranges* in command line buffer
#
# $4 - a private copy of $_end_pos from the above scope
#

(( next_word = 2 | 8192 ))

local __first_call="$1" __wrd="$2" __start_pos="$3" __end_pos="$4"
local __style __chars __opts __flag
integer __idx1 __idx2

# First call, i.e. command starts, i.e. "grep" token etc.
(( __first_call )) && {
    FAST_HIGHLIGHT[chroma-grep-counter]=0
    FAST_HIGHLIGHT[chroma-grep-next]=""
    FAST_HIGHLIGHT[chroma-grep-options]=1
    [[ ${__wrd:t} = fgrep ]] && FAST_HIGHLIGHT[chroma-grep-fixed]=1 || FAST_HIGHLIGHT[chroma-grep-fixed]=0
    return 1
} || {
    # Following call, i.e. not the first one.

    if (( in_redirection > 0 || this_word & 128 )) || [[ $__wrd == "<<<" ]]; then
        return 1
    fi

    # Check if chroma should end – test if token is of type
    # "starts new command", if so pass-through – chroma ends
    [[ "$__arg_type" = 3 ]] && return 2

    if [[ ${FAST_HIGHLIGHT[chroma-grep-next]} = value ]]; then
        FAST_HIGHLIGHT[chroma-grep-next]=""
        return 1
    fi
    if (( FAST_HIGHLIGHT[chroma-grep-options] )) && [[ "$__wrd" = -?* && -z ${FAST_HIGHLIGHT[chroma-grep-next]} ]]; then
        case "$__wrd" in
            (--) FAST_HIGHLIGHT[chroma-grep-options]=0 ;;
            (--fixed-strings) FAST_HIGHLIGHT[chroma-grep-fixed]=1 ;;
            (--regexp) FAST_HIGHLIGHT[chroma-grep-next]=pattern ;;
            (--file) FAST_HIGHLIGHT[chroma-grep-counter]=1; FAST_HIGHLIGHT[chroma-grep-next]=value ;;
            (--regexp=*|--file=*) FAST_HIGHLIGHT[chroma-grep-counter]=1 ;;
            (--after-context|--before-context|--context|--max-count|--include|--exclude|--exclude-dir|--label)
                FAST_HIGHLIGHT[chroma-grep-next]=value ;;
            (--*) ;;
            (*)
                __opts=${__wrd#-}
                while [[ -n $__opts ]]; do
                    __flag=${__opts[1]}
                    __opts=${__opts[2,-1]}
                    case $__flag in
                        (F) FAST_HIGHLIGHT[chroma-grep-fixed]=1 ;;
                        (A|B|C|m|e|f)
                            [[ $__flag = (e|f) ]] && FAST_HIGHLIGHT[chroma-grep-counter]=1
                            if [[ -z $__opts ]]; then
                                [[ $__flag = e ]] && FAST_HIGHLIGHT[chroma-grep-next]=pattern || FAST_HIGHLIGHT[chroma-grep-next]=value
                            fi
                            break ;;
                    esac
                done ;;
        esac
        # Detected option, add style for it.
        [[ "$__wrd" = --* ]] && __style=${FAST_THEME_NAME}double-hyphen-option || \
                                __style=${FAST_THEME_NAME}single-hyphen-option
    else
        if [[ ${FAST_HIGHLIGHT[chroma-grep-next]} = pattern ]] || (( ! FAST_HIGHLIGHT[chroma-grep-counter] )); then
            FAST_HIGHLIGHT[chroma-grep-counter]=1
            FAST_HIGHLIGHT[chroma-grep-next]=""
            (( FAST_HIGHLIGHT[chroma-grep-fixed] )) && return 1
            [[ "$__wrd" = \"* ]] && __style=${FAST_THEME_NAME}double-quoted-argument
            [[ "$__wrd" = \'* ]] && __style=${FAST_THEME_NAME}single-quoted-argument
            [[ "$__wrd" = \$\'* ]] && __style=${FAST_THEME_NAME}dollar-quoted-argument
            [[ -n "$__style" ]] && (( __start=__start_pos-${#PREBUFFER}, __end=__end_pos-${#PREBUFFER}, __start >= 0 )) && reply+=("$__start $__end ${FAST_HIGHLIGHT_STYLES[$__style]}")
            __style=""

            __chars="*+\\)([]^\$"
            __idx1=__start_pos
            __idx2=__start_pos
            while [[ "$__wrd" = (#b)[^$__chars]#([\\][\\])#((+|\*|\[|\]|\)|\(|\^|\$)|[\\](+|\*|\[|\]|\)|\(|\^|\$))(*) ]]; do
                if [[ -n "${match[3]}" ]]; then
                    __idx1+=${mbegin[3]}-1
                    __idx2=__idx1+${mend[3]}-${mbegin[3]}+1
                    (( __start=__idx1-${#PREBUFFER}, __end=__idx2-${#PREBUFFER}, __start >= 0 )) && reply+=("$__start $__end ${FAST_HIGHLIGHT_STYLES[${FAST_THEME_NAME}for-loop-operator]}")
                    __idx1=__idx2
                else
                    __idx1+=${mbegin[5]}-1
                fi
                __wrd="${match[5]}"
            done
        else
            # Handle paths, etc. normally - just pass-through to the big
            # highlighter (the main FSH highlighter, used before chromas).
            return 1
        fi
    fi
}

# Add region_highlight entry (via `reply' array).
#
# This is a common place of adding such entry, but any above
# code can do it itself (and it does) and skip setting __style
# to disable this code.
[[ -n "$__style" ]] && (( __start=__start_pos-${#PREBUFFER}, __end=__end_pos-${#PREBUFFER}, __start >= 0 )) && reply+=("$__start $__end ${FAST_HIGHLIGHT_STYLES[$__style]}")

# We aren't passing-through (no return 1 occured), do obligatory things ourselves.
(( this_word = next_word ))
_start_pos=$_end_pos

return 0

# vim:ft=zsh:et:sw=4
