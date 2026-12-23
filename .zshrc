# ============================================================================
# .zshrc — Shell Configuration Summary
# ============================================================================
#
# [Plugins]
#   zsh-completions, zsh-autosuggestions, zsh-syntax-highlighting
#   anyframe (fzf selector), zsh_codex (AI completion, iTerm only)
#
# [Prompt]
#   pure (iTerm), starship (default)
#
# [Navigation]
#   zoxide (cd replacement) .............. alias cd="z"
#   ghq + fzf ............................ cdg, gcd, fzf-src (^])
#   cdr (recent dirs + fzf) .............. cdr
#   chpwd_recent_dirs .................... auto-track recent dirs
#   chpwd_tab_color ...................... iTerm tab color by project
#
# [History]
#   fzf history search ................... ^R (percol_select_history)
#   directory-aware history .............. ZSH_HISTORY_DIR_FILE
#   SAVEHIST/HISTSIZE=100000, share_history, dedup
#
# [Tools]
#   eza (ls replacement) ................. ls() 関数。非対話 shell では stdin を塞ぐ
#   nvim ................................. alias vim="nvim"
#   lazygit .............................. alias lg="lazygit"
#   direnv (cached) ...................... auto env switching
#   mise (cached) ........................ runtime version manager
#   pyenv (lazy load) .................... on-demand init
#   n (Node.js) .......................... + .node-version check on chpwd
#   uv (cached completion)
#   Google Cloud SDK, bun, moonbit, ghcup
#   mtg <repo> ........................... 会議ライブアプリ (server 裏起動 + Chrome + claude)
#
# [Key Bindings]
#   ^R  history search     ^]  fzf-src (ghq)    ^F  forward-char
#   ^U  backward-kill-line ^K  insert-last-word  ^G  zsh_codex
#   ^Xe edit-command-line (iTerm)
#
# [Global Aliases]
#   G (grep), C (pbcopy), P (percol), X (xargs), PX (fzf|xargs)
#   A (alert on finish)
#
# [Safety]
#   rm → rmtrash, mv -i, cp -i, ln -i -v
#
# [Profiling]
#   enabled_prof=1 to activate zprof benchmarking
#
# ============================================================================

## ----- Plugins -----
#

ulimit -n 524288

enabled_prof=0
if [ $enabled_prof -eq 1 ]; then
  zmodload zsh/zprof
  zprof
fi



### zsh-utils
# mkdir -p ~/.zsh/plugins
# ghq get https://github.com/zsh-users/zsh-completions
# ghq get https://github.com/zsh-users/zsh-autosuggestions
# ghq get https://github.com/zsh-users/zsh-syntax-highlighting
# ghq get git@github.com:mollifier/anyframe.git
export ZSH_CODEX_PYTHON="$HOME/.pyenv/versions/3.10.12/bin/python3"

fpath=(~/.ghq/github.com/zsh-users/zsh-completions/src $fpath)
source $HOME/.ghq/github.com/zsh-users/zsh-autosuggestions/zsh-autosuggestions.plugin.zsh
source $HOME/.ghq/github.com/zsh-users/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

if [ "$TERM_PROGRAM" = "iTerm.app" ]; then
  source $HOME/.ghq/github.com/tom-doerr/zsh_codex/zsh_codex.plugin.zsh

  ### edit-command-line
  autoload -Uz edit-command-line
  zle -N edit-command-line
  bindkey '^xe' edit-command-line
fi



### chpwd_recent_dirs
autoload -Uz chpwd_recent_dirs cdr add-zsh-hook
add-zsh-hook chpwd chpwd_recent_dirs

## chpwd_tab_color
tab-color() {
    echo -ne "\033]6;1;bg;red;brightness;$1\a"
    echo -ne "\033]6;1;bg;green;brightness;$2\a"
    echo -ne "\033]6;1;bg;blue;brightness;$3\a"
}

tab-reset() {
    echo -ne "\033]6;1;bg;*;default\a"
}

# private リポは色を暗くして「注意」を直感的に示す。
# gh の結果はリモート URL をキーにキャッシュし、chpwd をブロックしない
# (初回は空を返してバックグラウンドで問い合わせ→次回 cd で反映)。
_tab_color_cache_dir="$HOME/.cache/tab-color-private"

# stdout: 1=private / 0=public / 空=不明(git 外・未キャッシュ)
_repo_is_private() {
  git rev-parse --is-inside-work-tree >/dev/null 2>&1 || return
  local url
  url=$(git config --get remote.origin.url 2>/dev/null)
  [ -n "$url" ] || return
  # gh は GitHub 以外のホストを判定できず、毎回失敗するプロセスが起動するだけなので除外する
  [[ $url == *github.com* ]] || return
  local key cache
  key=$(printf '%s' "$url" | md5 -q 2>/dev/null || printf '%s' "$url" | md5sum 2>/dev/null | cut -d' ' -f1)
  cache="$_tab_color_cache_dir/$key"
  if [ -f "$cache" ]; then
    cat "$cache"
    return
  fi
  command -v gh >/dev/null 2>&1 || return
  mkdir -p "$_tab_color_cache_dir"
  ( # cwd = 対象リポ。gh が成功したときだけキャッシュ (失敗時は次回リトライ)
    local out
    out=$(gh repo view --json isPrivate -q '.isPrivate' 2>/dev/null) || exit
    [ "$out" = true ] && echo 1 > "$cache" || echo 0 > "$cache"
  ) &!
}

chpwd_tab_color() {
  local r g b
  case $PWD/ in
    */.ghq/github.com/elzup/*) r=100 g=0 b=100;; # purple
    */.ghq/github.com/elzup-sandbox/*) r=100 g=100 b=255;; # blue
    */.ghq/github.com/planckunits/*) r=50 g=71 b=81;; # gray
    */.ghq/github.com/01-technologies/*) r=40 g=160 b=60;; # green
    */.ghq/git.miracleave.cloud/*) r=220 g=110 b=0;; # orange
    */.ghq/github.com/*o/*) r=255 g=255 b=200;; # light yellow
    */.ghq/github.com/*) r=100 g=100 b=100;; # base gray
    *) tab-reset; return;;
  esac
  if [ "$(_repo_is_private)" = 1 ]; then
    r=$((r / 2)) g=$((g / 2)) b=$((b / 2)) # private は暗く沈める
  fi
  tab-color $r $g $b
}

if [ "$TERM_PROGRAM" = "iTerm.app" ]; then
  add-zsh-hook chpwd chpwd_tab_color
  chpwd_tab_color
fi

# cmux は custom name が無い Workspace に選択中 Surface のタイトルを使う。
# agent が Surface をタスク名へ変えても主見出しはプロジェクト名のままにする。
_cmux_set_workspace_project_name() {
  [[ -n "$CMUX_WORKSPACE_ID" ]] || return
  command -v cmux >/dev/null 2>&1 || return

  local project_root project_name
  project_root=$(git rev-parse --show-toplevel 2>/dev/null) || project_root="$PWD"
  project_name="${project_root:t}"
  [[ -n "$project_name" ]] || return
  [[ "$project_name" = "$_CMUX_LAST_WORKSPACE_PROJECT_NAME" ]] && return

  # rename-workspace は 1 回 ~400ms かかり起動と cd を待たせるので、裏で投げて成否は見ない
  _CMUX_LAST_WORKSPACE_PROJECT_NAME="$project_name"
  command cmux rename-workspace --workspace "$CMUX_WORKSPACE_ID" "$project_name" >/dev/null 2>&1 &!
}

# cmux の Workspace Color は GUI 専用で CLI から変えられない (0.62.2 時点)。
# 代わりにサイドバーの status ピルで「どういう場所か」を色分けする。
# stdout: "<label> <#hex> <SF Symbol>"
_cmux_workspace_kind() {
  case $PWD/ in
    /tmp/*|/private/tmp/*|*/tmp/*|*/playground/*) echo "tmp #f59e0b hammer.fill"; return;;
  esac

  local root
  root=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "no-git #ef4444 exclamationmark.triangle.fill"; return; }

  case ${root:t} in
    dotfiles|agent-setup) echo "meta #a855f7 gearshape.fill"; return;;
  esac

  local url owner
  url=$(git config --get remote.origin.url 2>/dev/null)
  case $url in
    '') echo "local #2dd4bf internaldrive.fill"; return;;
    git@github-private:*) echo "sub #fde68a star.fill"; return;; # ~/.ssh/config の別アカウント用 Host
    *github.com[:/]*) ;;
    *) echo "other-host #eab308 server.rack"; return;;
  esac

  owner=${${url#*github.com[:/]}%%/*}
  case $owner in
    elzup) echo "elzup #3b82f6 person.fill";;
    planckunits) echo "planck #94a3b8 building.2.fill";;
    *) echo "github #22c55e globe";;
  esac
}

_cmux_set_workspace_kind() {
  [[ -n "$CMUX_WORKSPACE_ID" ]] || return
  command -v cmux >/dev/null 2>&1 || return

  local label color icon
  read -r label color icon <<< "$(_cmux_workspace_kind)"
  [[ "$label" = elzup || "$label" = planck || "$label" = github ]] &&
    [[ "$(_repo_is_private)" = 1 ]] && label="$label 🔒"

  local state="$label|$color|$icon"
  [[ "$state" = "$_CMUX_LAST_WORKSPACE_KIND" ]] && return
  _CMUX_LAST_WORKSPACE_KIND="$state"
  # cmux CLI は 1 回 ~400ms かかるので rename と同じく裏で投げる
  command cmux set-status kind "$label" --color "$color" --icon "$icon" \
    --workspace "$CMUX_WORKSPACE_ID" >/dev/null 2>&1 &!
}

if [[ -n "$CMUX_WORKSPACE_ID" ]]; then
  add-zsh-hook chpwd _cmux_set_workspace_project_name
  add-zsh-hook chpwd _cmux_set_workspace_kind
  _cmux_set_workspace_project_name
  _cmux_set_workspace_kind
fi

function set_name () {
  local dir_name
  if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    # Inside a Git repository
    local root_dir_name=$(basename "$(git rev-parse --show-toplevel)")
    local relative_path=$(git rev-parse --show-prefix)
    dir_name="${root_dir_name}/${relative_path}"
  else
    # Not inside a Git repository
    dir_name=$(basename "$PWD")
  fi
  echo -ne "\033]0;$dir_name\007"
}


if [ "$TERM_PROGRAM" = "WarpTerminal" ]; then
  # precmd_functions+=(set_name)
fi

### anyframe
fpath=($HOME/.ghq/github.com/mollifier/anyframe(N-/) $fpath)
autoload -Uz anyframe-init
anyframe-init
zstyle ":anyframe:selector:" command fzf

## direnv (cached)
_direnv_cache="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/direnv_hook.zsh"
if [[ ! -f "$_direnv_cache" || "$(command -v direnv)" -nt "$_direnv_cache" ]]; then
  mkdir -p "${_direnv_cache:h}"
  direnv hook zsh > "$_direnv_cache"
fi
source "$_direnv_cache"
unset _direnv_cache

### fzf utils
#  {{{ fzf utils
function percol-search-document() {
    if [ $# -ge 1 ]; then
        DOCUMENT_DIR=$*
    else
        DOCUMENT_DIR=($HOME/Dropbox)
        if [ -d $HOME/Documents ]; then
            DOCUMENT_DIR=($HOME/Documents $DOCUMENT_DIR)
        fi
    fi
    SELECTED_FILE=$(echo $DOCUMENT_DIR | \
        xargs find | \
        grep -E "\.(txt|md|pdf|key|numbers|pages|doc|xls|ppt)$" | \
        percol --match-method migemo)
    if [ $? -eq 0 ]; then
        echo $SELECTED_FILE | sed 's/ /\\ /g'
    fi
}
alias pd='percol-search-document'
alias gitsw='anyframe-widget-insert-git-branch'

# history search with fzf
function exists { which $1 &> /dev/null }
if exists fzf; then
    function percol_select_history() {
        local tac
        exists gtac && tac="gtac" || { exists tac && tac="tac" || { tac="tail -r" } }
        local selected
        # dedup + tag (" @ ") commands previously run in $PWD, all in a single awk pass
        selected=$(history -n 1 | eval $tac | awk -v dir="$PWD" -v dirfile="$ZSH_HISTORY_DIR_FILE" '
            BEGIN {
                if (dirfile != "") {
                    while ((getline line < dirfile) > 0) {
                        t = index(line, "\t")
                        if (t > 0 && substr(line, 1, t - 1) == dir)
                            dircmd[substr(line, t + 1)] = 1
                    }
                }
            }
            !seen[$0]++ { print ($0 in dircmd ? " @ " : "   ") $0 }
        ' | fzf --exact --no-sort --scheme=history --layout=reverse --query "$LBUFFER")
        if [ $? -eq 0 ]; then
            BUFFER="${selected#???}"
            CURSOR=$#BUFFER
        fi
        zle reset-prompt
    }
fi

# }}}

### ghq
# {{{ ghq

_GHQ_CACHE="$HOME/.cache/ghq-list"
zmodload -F zsh/stat b:zstat
zmodload -F zsh/datetime p:EPOCHSECONDS

function _ghq_list_cached () {
  if [ ! -f "$_GHQ_CACHE" ] || (( EPOCHSECONDS - $(zstat +mtime "$_GHQ_CACHE") > 3600 )); then
    mkdir -p "${_GHQ_CACHE:h}"
    ghq list -p > "$_GHQ_CACHE"
  fi
}

function cdg () {
  _ghq_list_cached
  local selected_dir=$(fzf --exact --layout=reverse --query "$*" < "$_GHQ_CACHE")
  if [ -n "$selected_dir" ]; then
    cd "${selected_dir}"
  fi
}

function cdg-refresh () {
  rm -f "$_GHQ_CACHE"
  _ghq_list_cached
  echo "ghq cache refreshed"
}

# claude セッションを丸ごと別 repo dir へ引っ越す (session ごと移動)
# セッション履歴 ~/.claude/projects/<slug>/<id>.jsonl を移動先スラグへ mv する
# usage: ccmv [target-dir] [session-id]
#   省略時: 移動先を ghq+fzf 選択 / 現 dir の最新セッションを移動
# 注意: 実行中のセッションは exit してから。移動先で `claude --resume <id>`
function ccmv () {
  local proj="$HOME/.claude/projects"
  local target="$1"
  if [ -z "$target" ]; then
    _ghq_list_cached
    target=$(fzf --exact --layout=reverse < "$_GHQ_CACHE")
  fi
  [ -n "$target" ] || return 1
  target="${target:A}"
  [ -d "$target" ] || { echo "no dir: $target" >&2; return 1 }

  local cur_slug="${PWD//[\/.]/-}"
  local dst_slug="${target//[\/.]/-}"
  local sid="$2" src
  if [ -n "$sid" ]; then
    src="$proj/$cur_slug/$sid.jsonl"
  else
    src=$(ls -t "$proj/$cur_slug"/*.jsonl 2>/dev/null | head -1)
    sid="${${src:t}:r}"
  fi
  [ -f "$src" ] || { echo "session not found: $src" >&2; return 1 }

  mkdir -p "$proj/$dst_slug"
  mv "$src" "$proj/$dst_slug/"
  echo "moved: $sid -> $target"
  echo "resume: cd ${target} && claude --resume $sid"
}

# project dashboard (dash-viz) を開く
# usage: pdash              今いるリポ (ghq 外は HTML を生成して開く)
#        pdash owner/repo.. 指定リポ
#        pdash -a           全リポ横断 SPA
function pdash () {
  local ghq_root="$HOME/.ghq"
  if [ "$1" = "-a" ]; then
    open "$HOME/.agent/diagrams/dash.html"
    return
  fi
  if [ $# -gt 0 ]; then
    open "https://dash.bayalhost/?repo=${(j:,:)@}"
    return
  fi

  local root
  root=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "pdash: not in a git repo" >&2; return 1 }
  [ -f "$root/.metarc/log/events.jsonl" ] || { echo "pdash: no log: $root/.metarc/log/events.jsonl" >&2; return 1 }
  if [[ "$root" == "$ghq_root"/* ]]; then
    open "https://dash.bayalhost/?repo=${root#$ghq_root/}"
    return
  fi
  (cd "$root" && node "$HOME/.agents/skills/dash-viz/scripts/render.ts") && open "$root/.metarc/dashboard.html"
}

# 会議ライブアプリ (elzup/mtg-note)。dev server を裏で上げ、Chrome で開き、手前で claude を起動する
#   mtg <owner/name|path|.> [--session]   引数なしは fzf で選ぶ
#   mtg stop                              dev server を止める
function mtg () {
  local app="$HOME/.ghq/github.com/elzup/mtg-note"
  local state="$HOME/.cache/mtg-live"   # 今どのリポで動いているか (起動し直しの判定用)
  local log="$state.log"
  local url="http://mtg-live.localhost:1355"
  local pids
  pids=$(pgrep -f "portless run --name mtg-live")
  if [ "$1" = "stop" ]; then
    [ -n "$pids" ] && kill ${(f)pids} && echo "mtg: stopped" || echo "mtg: not running"
    rm -f "$state"
    return
  fi

  local repo="$1"
  if [ -z "$repo" ]; then
    _ghq_list_cached
    repo=$(fzf --exact --layout=reverse --prompt "mtg repo> " < "$_GHQ_CACHE") || return 1
  elif [ "$repo" = "." ]; then
    repo=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "mtg: not in a git repo" >&2; return 1 }
  elif [ -d "$GHQ/$repo" ]; then
    repo="$GHQ/$repo"
  fi
  [ -d "$repo" ] || { echo "mtg: repo not found: $repo" >&2; return 1 }
  repo=${repo:A}
  (( $# )) && shift   # fzf で選んだときは引数が無く、zsh の shift はエラーを出す

  if [ -n "$pids" ] && [ "$(cat "$state" 2>/dev/null)" = "$repo" ]; then
    echo "mtg: server already running for ${repo:t}"
  else
    # 別リポで動いていたら止めてから上げ直す (portless の名前 mtg-live は 1 つしか持てない)
    [ -n "$pids" ] && kill ${(f)pids} && sleep 1
    echo "$repo" > "$state"
    (cd "$app" && MTG_NO_COPY=1 nohup node scripts/live.ts "$repo" "$@" > "$log" 2>&1 &!)
    echo "mtg: server starting for ${repo:t} (log: $log)"
  fi

  # 準備できたら開く。待つのは裏で (claude の起動を待たせない)
  ( for _ in {1..30}; do curl -sf -o /dev/null "$url" && { open -a "Google Chrome" "$url"; break }; sleep 0.5; done &! )

  cd "$app" && claude --add-dir "$repo"
}

# `ghq root` は ~65ms かかるので既定の場所を先に見る
GHQ="$HOME/.ghq/github.com"
[[ -d $GHQ ]] || GHQ=`ghq root`/github.com
ME=`git config --get user.name`
export GHQ_GET_OPTIONS="--depth=1 --single-branch"


gcd() {
    ghq get $1
    if [ `dirname "$1"` = "." ]; then
        cd $GHQ/$ME/$1
    else
        cd $GHQ/$1
    fi
}
alias grep="grep --color=auto"

function ghq-new() {
  NEW_PROJ_PATH=$GHQ/elzup/$1
  mkdir -p $NEW_PROJ_PATH
  cd $NEW_PROJ_PATH
}

mkdev () {
	if [ ! -n "$1" ]
	then
		echo "Usage: mkdev dir-name [org-name]"
		return
	fi
	local dirName=$1
	local rootDir=$(ghq root)
	local githubUser="github.com/$(git config user.name)"
	if echo "${dirName}" | grep --color=auto --exclude-dir={.bzr,CVS,.git,.hg,.svn} -q "/"
	then
		githubUser="github.com"
	fi
	local devPath="${rootDir}/${githubUser}/${dirName}"
	mkdir -p ${devPath}
	cd ${devPath}
}

function fzf-src () {
  local selected_dir=$(ghq list -p | fzf --exact --query "$LBUFFER")
  if [ -n "$selected_dir" ]; then
    BUFFER="cd ${selected_dir}"
    zle accept-line
  fi
  zle clear-screen
}
zle -N fzf-src
bindkey '^]' fzf-src


# }}}

### pyenv (lazy load)
export PYENV_VIRTUALENV_INIT=0
pyenv() {
  unfunction pyenv
  eval "$(command pyenv init -)"
  pyenv "$@"
}

### pure-prompt


if [ "$TERM_PROGRAM" = "iTerm.app" ]; then
  export PURE_PROMPT_SYMBOL="❯"
  zmodload zsh/nearcolor
  autoload -U promptinit; promptinit
  PURE_CMD_MAX_EXEC_TIME=10
  
  zstyle :prompt:pure:git:stash show yes
  
  prompt pure
fi

# PROMPT='%(?.%F{magenta}△.%F{red}▲)%f '


###star ship
# eval "$(starship init zsh)"

## ----- Basic -----

# mode -e emacs, -v vim
bindkey -e
# bindkey -v

export EDITOR=nvim       # エディタをnvimに設定
export LANG=ja_JP.UTF-8  # 文字コードをUTF-8に設定
export KCODE=u           # KCODEにUTF-8を設定
export AUTOFEATURE=true  # autotestでfeatureを動かす

# User configuration

# 単語消去で"消す"文字
export WORDCHARS='*?_-.[]~=&;!#$$&^(){}<>'
## =command を command のパス名に展開する
setopt equals

# {{{ styles
export CLICOLOR=1
export LSCOLORS=Exfxcxdxbxegedabagacad
export LS_COLORS='di=01:ln=35:so=32:pi=33:ex=31:bd=36;01:cd=33;01:su=31;40;07:sg=36;40;07:tw=32;40;07:ow=33;40;07:'

#
zstyle ':completion:*:default' menu select=2
zstyle ':completion:*:default' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*:processes' command "ps -u $USER"
zstyle ':completion:*' verbose yes
zstyle ':completion:*' completer _expand _complete _match _prefix _approximate _list _history
zstyle ':completion:*:messages' format '%F{YELLOW}%d'$DEFAULT
zstyle ':completion:*:warnings' format '%F{RED}No matches for:''%F{YELLOW} %d'$DEFAULT
zstyle ':completion:*:descriptions' format '%F{YELLOW}completing %B%d%b'$DEFAULT
zstyle ':completion:*:options' description 'yes'
zstyle ':completion:*' group-name ''
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=*' 'l:|=* r:|=*'
zstyle ':completion:*:*:vim:*:*files' ignored-patterns '*.png' '*.jpg' '*.jpeg' '*.pdf'
zstyle ':completion:*:*:gvim:*:*files' ignored-patterns '*.png' '*.jpg' '*.jpeg' '*.pdf'
zstyle ':completion:*' matcher-list '' 'm:{[:lower:]}={[:upper:]}' '+m:{[:upper:]}={[:lower:]}'
zstyle ':completion:*' file-sort modification

# }}}

### history
# .zsh_hisotry の上限
export SAVEHIST=100000
export HISTSIZE=100000
export HISTFILE=~/.zsh_history
setopt share_history
setopt extended_history
setopt hist_ignore_dups           # 前と重複する行は記録しない
setopt hist_ignore_all_dups       # 履歴中の重複行をファイル記録前に無くす
setopt hist_ignore_space          # 行頭がスペースのコマンドは記録しない

setopt hist_find_no_dups          # 履歴検索中、(連続してなくとも)重複を飛ばす
setopt hist_reduce_blanks         # 余分な空白は詰めて記録
setopt hist_no_store              # histroyコマンドは記録しない

# history with directory tracking
export ZSH_HISTORY_DIR_FILE=~/.zsh_history_dir

preexec_record_dir() {
    echo "$PWD	$1" >> "$ZSH_HISTORY_DIR_FILE"
}
autoload -Uz add-zsh-hook
add-zsh-hook preexec preexec_record_dir

# yarn completion

# autoload -U +X compinit && compinit
autoload -Uz compinit
# fork (date/stat) を避けるため glob qualifier で鮮度判定する。
# 旧: 日付が変わったら再生成。新: 20h 以内に更新済みなら -C で security check を skip。
if [[ -n ~/.zcompdump(#qN.mh-20) ]]; then
  compinit -C
else
  compinit
fi

# autoload -U +X bashcompinit && bashcompinit


### alias
# {{{ alias

### bind
bindkey "^U" backward-kill-line
bindkey '^]f'   vi-find-next-char
bindkey '^]b' vi-find-prev-char
autoload smart-insert-last-word
zle -N insert-last-word smart-insert-last-word
bindkey '^k' insert-last-word # → alt(meta) + .

# overwrap options alias
alias lsa="ls -a"
alias mv="mv -i"
alias rm="rmtrash"
alias rmdir="rmtrash -d"  # rmtrash (TBXark) 0.6+ has no rmdirtrash binary
alias sl="ls"
alias lg="lazygit"
alias obsi='open -a "Obsidian"'

alias cp="cp -i"	#上書きを確認

alias grep="grep --color=auto"
alias fgrep="fgrep --color=auto"
alias egrep="egrep --color=auto"

alias GREP_OPTIONS=""

alias ln="ln -i -v"
function cdr () {
  local -a recent repos
  recent=(${(f)"$(sed "s/^\$'//;s/'$//" ~/.chpwd-recent-dirs)"})
  # 一度も cd していない ghq リポジトリ (clone 直後など) も最近の後ろに並べる。
  # ghq list は重いと数秒かかるので glob で直接拾う
  repos=(~/.ghq/*/*/*(/e:'[[ -e $REPLY/.git ]]':N))
  local selected_dir=$(print -rl -- $recent ${repos:|recent} | fzf --exact --layout=reverse --no-sort --query "$*")
  if [ -n "$selected_dir" ]; then
    cd "${selected_dir}"
  fi
}


### usefuls

# alias npm=prioritize-yarn

# extra cd
alias ..="cd ../"
alias ...="cd ../../"
alias ....="cd ../../../"

alias basename-current='basename ${PWD}'
alias basename-parent='echo `basename ${PWD%/*}`/`basename $PWD`'
alias reponame=basename-parent

alias rsync-e="rsync -rtvpl --exclude-from=.rsyncignore"
alias rsync-n="rsync -nrtvpl"
alias rsync-en="rsync -nrtvpl --exclude-from=.rsyncignore"
alias chmox="chmod +x"

# Agent / MCP
alias mcp-cleanup="bash $HOME/.agent/skills/mcp-cleanup/cleanup.sh"

alias ktest='kotlinc Main.kt && oj t -c "kotlin MainKt" -d ./tests/'

function duh() {
  du -h -d 1 $1 | sort -h
}
function randpw(){
  openssl rand -base64 12 | fold -w 12 | head -1
}

# gignore <dir>: ディレクトリ全体を ignore する .gitignore を設置
function gignore() {
  local dir="${1:?usage: gignore <dir>}"
  if [ -f "$dir" ]; then
    echo "gignore: not a directory (file given): $dir" >&2
    return 1
  fi
  if [ ! -d "$dir" ]; then
    echo "gignore: no such directory: $dir" >&2
    return 1
  fi
  # '../.' 等を絶対パスに正規化 (zsh :a modifier)
  local target="${dir:a}/.gitignore"
  if [ -e "$target" ]; then
    echo "gignore: already exists: $target" >&2
    return 1
  fi
  echo '*' > "$target"
  echo "created: $target"
}
compdef '_files -/' gignore

funciton pathname() {
  basename "$PWD"
}

function pwdf() {
  local selected
  selected=$(ls -1A | fzf --preview 'ls -lh {}' --prompt 'pwdf> ') || return
  local fullpath="${PWD}/${selected}"
  local result="${fullpath/#$HOME/~}"
  echo "$result"
  echo -n "$result" | pbcopy
}

# gnome-open
alias gopen="gnome-open"

alias python="python3"
alias ipython="ipython3"
alias pip="pip3"
alias htop="sudo htop"

alias unzipjar="jar xvf"
alias xmod="xmodmap ~/.Xmodmap"
alias shutdown="sudo shutdown"
alias yaourt="yaourt --noconfirm"
alias dc="docker compose"
alias ts-node="tsx"
alias da="direnv allow"
alias run-cpp="$HOME/.ghq/github.com/elzup/c-playground/run-cpp"

alias novel="code ~/.ghq/github.com/elzup/novel"
alias pg="code ~/.ghq/github.com/elzup/jupyter-notebook-pg"
alias poem=novel
alias memo="vim ~/memos/free"

# lang change
alias lange="LANG=C"
alias langj="LANG=ja_JP.UTF-8"

# rails
# alias rails="./bin/rails"
alias rake="./bin/rake"

alias tig="tig --all"

# ping
alias pingoogle="ping -c 3 www.google.com"
alias ctags='/usr/local/Cellar/ctags/5.8_1/bin/ctags'

alias m='vim ~/memos/memo.md'

# get screen resolution 解像度
# 格言一つ発射
alias random_saying="cat ~/memos/saying.txt | gshuf -n 1"
alias saying="python ~/memos/random_say.py"
alias screensize="xdpyinfo | grep 'dimensions' | egrep -o '[0-9]+x[0-9]+' | head -1"
alias firefoxp="firefox -P answer --new-instance"

alias intellij="open -a IntelliJ\ IDEA\ CE"
alias rubymine="open -a RubyMine"
alias webstorm="open -a WebStorm"
alias androidstudio="open -a Android\ Studio ."
alias ghostty="open -a /Applications/Ghostty.app"

alias geai="open https://github.com/elzup/admin/issues"

# react native
alias rn="react-native"


### extensions
#
alias -s c=vim
alias -s C=vim
alias -s cpp=vim
alias -s h=vim
alias -s html=vim
alias -s java=vim
alias -s rb=ruby
alias -s py=python
alias -s txt=vim
alias -s xhtml=vim
alias -s xml=vim
alias -s zip=zipinfo

alias -s php=php

alias -s ino=arduino

alias -s png=eog
alias -s jpg=eog
alias -s jpeg=eog
alias -s gif=eog
alias -s bmp=eog
alias -s asta=astah


### end pipe

# char alias
alias -g G="| rg"
alias -g C='| xsel --input --clipboard'
alias -g P='| percol'
alias -g X='| xargs'
alias -g PX='| fzf | xargs'

alias alert="osascript -e 'display notification \"🕐 get work!\" with title \"Command Finish!\"' -e 'beep 2'"
alias -g A="&& osascript -e 'display notification \"🕐 get work!\" with title \"Command Finish!\"' -e 'beep 2'"

#stdoutをクリップボードへ
alias -g toclip=" | xsel -bi"
#stdout+stderrをクリップボードへ
alias -g toclipall=" 2>&1 | xsel -bi"
#stdoutをクリップボードとstdoutへ
alias -g andclip=" | (cat 1>&2 | xsel -bi) 2>&1"
#stdout+stderrをクリップボードとstdoutへ
alias -g andclipall=" 2>&1 | (cat 1>&2 | xsel -bi) 2>&1"

# less after hilight
lessc() {
  if [[ -z "$1" ]]; then
    echo "Usage: less-c <filename>"
    return 1
  fi

  # ccze がインストールされているか確認
  if command -v ccze >/dev/null 2>&1; then
    ccze -A < "$1" | less -R

  # `pygmentize` がインストールされているか確認
  # elif command -v pygmentize >/dev/null 2>&1; then
  #   pygmentize -g "$1" | less -R
  # `source-highlight` がインストールされているか確認
  fi
}


# }}}
# {{{ mac

if [[ $OSTYPE == darwin* ]]; then
    # ls は eza。alias ではなく関数にしてあるのは、非対話 shell 用の分岐を
    # 持たせるため。オプションは 2 箇所で使うので local 配列に名前を付ける
    # (グローバル変数にすると shell-snapshot に載らず agent 側で消える)。
    ls() {
        local -a eza_opts=(-l --icons --group-directories-first --time-style=long-iso)

        # ここは is_human_terminal ではなく stdin が tty かで判定する。
        # 危険なのは「誰が叩いたか」ではなく「eza が stdin を読むか」であり、
        # それを決めるのは stdin が tty かどうかだけだから。
        if [[ -t 0 ]]; then
            eza $eza_opts "$@"
            return
        fi

        # 非対話 shell (coding agent の Bash ツール) 向け。
        # eza v0.23.5 は stdin が tty でないと --stdin 無しでも stdin を
        # ファイル名一覧として読む。agent の shell は stdin が閉じない unix
        # socket のことがあり、対象パス無しで呼ぶと read で永久にブロックする。
        # 対象パスを明示し、stdin も塞いで二重に防ぐ。
        # 出典: elzup/pc-help-report reports/case/cd-heredoc-bash-hang.md
        local -a operands=(${@:#-*})
        if (( ${#operands} )); then
            eza $eza_opts "$@" < /dev/null
        else
            eza $eza_opts "$@" . < /dev/null
        fi
    }
    alias -g C='| pbcopy'

    alias gvim="mvim"

    # path=(/Applications/ ~/bin(N-/) /usr/local/bin(N-/) ${path})

    alias firefox="open -a Firefox"
    alias firefoxp='/Applications/Firefox.app/Contents/MacOS/firefox-bin -P "answer" &'
    alias safari="open -a Safari"
    alias prev="open -a Preview"
    alias finder="open -a Finder"
    alias chrome="open -a Google\ Chrome"
    alias vim="nvim"

    # wines
    alias -s exe=wine
fi

# }}}
# {{{ windows
if [ -f /proc/version ] && grep -qi microsoft /proc/version; then
    alias open="explorer.exe"
fi
# }}}

# {{{ hello
# FLAG_KYOKO_KYOKO_TOSHINO
# }}}


zstyle ':chpwd:*' recent-dirs-max 3000
# 人間が叩いている端末かどうか。coding agent (Claude Code / Codex / kimi / agy)
# の Bash ツールは非対話 shell なので偽になる。agent ごとの環境変数を見るより
# 移植性が高い。
#
# 変数ではなく関数なのは、Claude Code の shell-snapshot が複製するのが関数と
# alias と PATH だけで、ユーザ定義変数は agent 側に届かないため。加えて判定は
# 定義時ではなく呼び出し時でなければならない (snapshot 生成元は対話 shell)。
#
# 呼び出し側は必ず肯定形で使う (`is_human_terminal && 処理`)。否定形にすると、
# 万一この関数が届かなかったときに command not found が非ゼロを返して処理が
# 走ってしまう。
is_human_terminal() { [[ -o interactive ]] }

# cd のたびに ls する。agent 側では走らせない (引数なしの eza が stdin を
# 読んでブロックするため。ls() のコメント参照)。
function chpwd() { is_human_terminal && ls }


# export NVM_DIR="$HOME/.nvm"
# [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
# [ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion

# The next line updates PATH for the Google Cloud SDK.
if [ -f '/Users/hiro/google-cloud-sdk/path.zsh.inc' ]; then . '/Users/hiro/google-cloud-sdk/path.zsh.inc'; fi

# The next line enables shell command completion for gcloud.
if [ -f '/Users/hiro/google-cloud-sdk/completion.zsh.inc' ]; then . '/Users/hiro/google-cloud-sdk/completion.zsh.inc'; fi


# uv-zsh-completion (cached)
_uv_cache="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/uv_completion.zsh"
if [[ ! -f "$_uv_cache" || "$(command -v uv)" -nt "$_uv_cache" ]]; then
  mkdir -p "${_uv_cache:h}"
  uv generate-shell-completion zsh > "$_uv_cache"
fi
source "$_uv_cache"
unset _uv_cache

# shell gpt


function sgpt_completion() {
    # 現在の行全体を取得
    local current_line=$(fc -ln -1 | sed 's/^\s*//')

    # 最後の単語を抽出（例: 未完成部分）
    local last_word=$(echo "$current_line" | awk '{print $NF}')

    # 最後の単語だけを ChatGPT に送信して補完候補を取得
    local suggestion=$(sgpt "$last_word" 2>/dev/null)

    # fzf を使って候補を選択（任意）
    if command -v fzf &>/dev/null; then
        suggestion=$(echo "$suggestion" | fzf --prompt="Select suggestion: ")
    fi

    # 補完結果を現在の行に追加
    if [ -n "$suggestion" ]; then
        # 現在の行に続きとして補完を追加
        print -z "${current_line%$last_word}$last_word$suggestion"
    fi
}
# unbindkey '^G'
# bindkey '^G' sgpt_completion


plugins=(zsh_codex)
zle -N create_completion
bindkey '^G' create_completion


### yaji
function y() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
	yazi "$@" --cwd-file="$tmp"
	if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
		builtin cd -- "$cwd"
	fi
	rm -f -- "$tmp"
}


### bench mark

# zsh zshrc bentch mark
if [ $enabled_prof -eq 1 ]; then
  if (which zprof > /dev/null 2>&1) ;then
    zprof
  fi
fi

bindkey "^F" forward-char
# if [ "$TERM_PROGRAM" = "WarpTerminal" ]; then
  # starship (cached)
  _starship_cache="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/starship_init.zsh"
  if [[ ! -f "$_starship_cache" || "$(command -v starship)" -nt "$_starship_cache" ]]; then
    mkdir -p "${_starship_cache:h}"
    starship init zsh > "$_starship_cache"
  fi
  source "$_starship_cache"
  unset _starship_cache
# fi

# Ghostty uses xterm-ghostty which tig doesn't recognize
if [ "$TERM_PROGRAM" = "ghostty" ]; then
  export TERM=xterm-256color
  # Reset kitty keyboard protocol and terminal state on each prompt.
  # Programs (e.g. claude) may enable it and not clean up on exit,
  # leaving the terminal sending extended escape sequences (backspace broken, etc).
  _reset_keyboard_protocol() { printf '\e[<u'; stty sane 2>/dev/null }
  add-zsh-hook precmd _reset_keyboard_protocol
fi
export TERMINFO=~/.terminfo

alias bison="/usr/local/opt/bison/bin/bison"

[[ "$TERM_PROGRAM" == "vscode" ]] && . "$(code --locate-shell-integration-path zsh)"



# mise (cached)
_mise_cache="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/mise_activate.zsh"
if [[ ! -f "$_mise_cache" || "$(command -v mise)" -nt "$_mise_cache" ]]; then
  mkdir -p "${_mise_cache:h}"
  mise activate zsh > "$_mise_cache"
fi
source "$_mise_cache"
unset _mise_cache

# claude

[ -f "/Users/hiro/.ghcup/env" ] && . "/Users/hiro/.ghcup/env" # ghcup-env

# codepack
export COREPACK_ENABLE_AUTO_PMM=0


# moonbit
export PATH="$HOME/.moon/bin:$PATH"


if exists fzf; then
    zle -N percol_select_history
    bindkey '^R' percol_select_history
fi

# bun completions
[ -s "/Users/hiro/.bun/_bun" ] && source "/Users/hiro/.bun/_bun"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

# Vite+ bin (https://viteplus.dev)
. "$HOME/.vite-plus/env"

# zoxide (must be at the end of .zshrc)
if [[ -o interactive ]]; then
  eval "$(zoxide init zsh)"
  alias cd="z"
fi


# Added by Antigravity CLI installer
export PATH="/Users/hiro/.local/bin:$PATH"

# kimi-code
export PATH="/Users/hiro/.kimi-code/bin:$PATH"

# Added by Kiri: its docker and kiri commands (kiri setup --uninstall removes this)
case ":$PATH:" in *":$HOME/.kiri/bin:"*) ;; *) export PATH="$PATH:$HOME/.kiri/bin" ;; esac

# agent (Claude Code など) の非対話 shell では対話用の alias を打ち消す。
# 末尾に置くのは PATH 等を全部通したあとで上書きするため。詳細は agent.zsh 側。
if [[ -n "$CLAUDECODE" && ! -o interactive ]]; then
  _agent_rc="$HOME/.ghq/github.com/elzup/agent-setup/shell/agent.zsh"
  [[ -f "$_agent_rc" ]] && source "$_agent_rc"
  unset _agent_rc
fi
