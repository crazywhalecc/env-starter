#!/bin/bash

tmp_dir="/tmp" # 临时目录
tools_url="https://api.zhamao.xin/tools" # 工具的源仓库地址
unix_s=$(uname -s)
initial_download_cmdline="curl"
unix_release=$(
    marked_release=""
    if [ "$unix_s" = "Linux" ]; then
        echo $HOME | grep com.termux >/dev/null
        if [ $? == 0 ]; then
            marked_release="termux"
        elif [ -f "/etc/redhat-release" ]; then
            if [ "$(cat /etc/redhat-release | awk '{print $1}' | grep -v '^$')" = "CentOS" ]; then
                marked_release="CentOS"
            else
                marked_release="unknown"
            fi
        elif [ -f "/etc/os-release" ]; then
            cat /etc/os-release | grep Alpine > /dev/null
            if [ $? == 0 ]; then
                marked_release="Alpine"
            fi
        fi
        if [ "$marked_release" = "" ]; then
            if [ -f "/etc/issue" ]; then
                marked_release=$(cat /etc/issue | grep -v '^$' | awk '{print $1}')
            else
                marked_release="unknown"
            fi
        fi
    elif [ "$unix_s" = "Darwin" ]; then
        marked_release=$(sw_vers | grep ProductName | awk '{print $2" "$3" "$4}')
    fi
    echo $marked_release
)
unix_release=$(echo $unix_release | xargs)
help_banner="====== $unix_release-"$(uname -m)"("$(whoami)") ======"
kali_apt_source="http://mirrors.tuna.tsinghua.edu.cn/kali"
ubuntu_apt_ver="xenial"
centos_ver=""
is_ports=""

trap 'onCtrlC' INT
function onCtrlC() {
    echo "" && echo "Bye" && exit
}

# 一些特殊的发行版进行的操作
case $unix_release in
"termux") tmp_dir=$(cd "$HOME/../usr/tmp" && pwd) ;;
"CentOS") centos_ver=$(cat /etc/redhat-release | sed -r 's/.* ([0-9]+)\..*/\1/') ;;
"Mac OS X") unix_release=$unix_release"-"$(sw_vers -productVersion) ;;
esac

if command -v curl >/dev/null 2>&1; then initial_download_cmdline="curl"; else initial_download_cmdline="wget"; fi

function down_file() {
    if [ "$initial_download_cmdline" = "curl" ]; then curl -fsSL $1 -o $2; else wget -O $2 $1; fi
}

_lib_list=$tmp_dir"/list_input_a384.sh"
if [ ! -f "$_lib_list" ]; then
    _lib_list="./lib/list_input.sh"
    if [ ! -f "$_lib_list" ]; then
        _lib_list=$tmp_dir"/list_input_a384.sh"
        down_file $tools_url/lib/list_input.sh $_lib_list
    fi
fi
source $_lib_list

###################### tools part ###############################################
function install_test() {
    which $1 >/dev/null
    if [ $? != 0 ]; then
        operate_confirm "$1 还没有安装，是否确认安装？" && install_software $1
    fi
}
function install_software() {
    if [ "$unix_s" = "Linux" ]; then
        case $unix_release in
        "Kali" | "Ubuntu" | "Debian" | "Raspbian" | 'Pop!_OS') sudo apt-get install $1 -y ;;
        "termux") pkg install $1 -y ;;
        "CentOS") sudo yum install $1 -y ;;
        "Alpine") apk add $1 ;;
        esac
    elif [ "$unix_s" = "Darwin" ]; then
        brew install $1
    fi
}
function operate_confirm() {
    echo -n $(color_yellow "$1 [Y/n]  ")
    read operate
    operate=$(echo $operate | tr A-Z a-z)
    if [[ "$operate" = "y" || "$operate" = "" ]]; then
        return 0
    else
        return 1
    fi
}
function ubuntu_apt_source() {
    echo "#script generated
# 默认注释了源码镜像以提高 apt update 速度，如有需要可自行取消注释
deb https://mirrors.tuna.tsinghua.edu.cn/ubuntu$is_ports/ $ubuntu_apt_ver main restricted universe multiverse
# deb-src https://mirrors.tuna.tsinghua.edu.cn/ubuntu$is_ports/ $ubuntu_apt_ver main restricted universe multiverse
deb https://mirrors.tuna.tsinghua.edu.cn/ubuntu$is_ports/ $ubuntu_apt_ver-updates main restricted universe multiverse
# deb-src https://mirrors.tuna.tsinghua.edu.cn/ubuntu$is_ports/ $ubuntu_apt_ver-updates main restricted universe multiverse
deb https://mirrors.tuna.tsinghua.edu.cn/ubuntu$is_ports/ $ubuntu_apt_ver-backports main restricted universe multiverse
# deb-src https://mirrors.tuna.tsinghua.edu.cn/ubuntu$is_ports/ $ubuntu_apt_ver-backports main restricted universe multiverse
deb https://mirrors.tuna.tsinghua.edu.cn/ubuntu$is_ports/ $ubuntu_apt_ver-security main restricted universe multiverse
# deb-src https://mirrors.tuna.tsinghua.edu.cn/ubuntu$is_ports/ $ubuntu_apt_ver-security main restricted universe multiverse

# 预发布软件源，不建议启用
# deb https://mirrors.tuna.tsinghua.edu.cn/ubuntu$is_ports/ $ubuntu_apt_ver-proposed main restricted universe multiverse
# deb-src https://mirrors.tuna.tsinghua.edu.cn/ubuntu$is_ports/ $ubuntu_apt_ver-proposed main restricted universe multiverse
"
}

function debian_apt_source() {
    echo "#script generated
# 默认注释了源码镜像以提高 apt update 速度，如有需要可自行取消注释
deb https://mirrors.tuna.tsinghua.edu.cn/debian/ $ubuntu_apt_ver main contrib non-free
# deb-src https://mirrors.tuna.tsinghua.edu.cn/debian/ $ubuntu_apt_ver main contrib non-free
deb https://mirrors.tuna.tsinghua.edu.cn/debian/ $ubuntu_apt_ver-updates main contrib non-free
# deb-src https://mirrors.tuna.tsinghua.edu.cn/debian/ $ubuntu_apt_ver-updates main contrib non-free
deb https://mirrors.tuna.tsinghua.edu.cn/debian/ $ubuntu_apt_ver-backports main contrib non-free
# deb-src https://mirrors.tuna.tsinghua.edu.cn/debian/ $ubuntu_apt_ver-backports main contrib non-free
deb https://mirrors.tuna.tsinghua.edu.cn/debian-security $ubuntu_apt_ver/updates main contrib non-free
# deb-src https://mirrors.tuna.tsinghua.edu.cn/debian-security $ubuntu_apt_ver/updates main contrib non-free
"
}

###################### color part ###############################################
function color_red() { echo -n -e "\033[31m"$*"\033[0m\n"; }
function color_green() { echo -n -e "\033[32m"$*"\033[0m\n"; }
function color_yellow() { echo -n -e "\033[33m"$*"\033[0m\n"; }
function color_blue() { echo -n -e "\033[34m"$*"\033[0m\n"; }
function color_pink() { echo -n -e "\033[35m"$*"\033[0m\n"; }
function color_lightblue() { echo -n -e "\033[36m"$*"\033[0m\n"; }
function color_white() { echo -n -e "\033[37m"$*"\033[0m\n"; }
function color_black() { echo -n -e "\033[30m"$*"\033[0m\n"; }
function color_gold() { echo -n -e "\033[38;5;214m"$*"\033[0m\n"; }
function color_gray() { echo -n -e "\033[38;5;59m"$*"\033[0m\n"; }
function color_lightlightblue() { echo -n -e "\033[38;5;63m"$*"\033[0m\n"; }

####################### 功能函数 part #############################################
function install_homebrew() {
    cd /tmp
    git clone https://github.com/Homebrew/install.git
    sed -ie 's/BREW_REPO="https:\/\/github.com\/Homebrew\/brew"/BREW_REPO="https:\/\/mirrors.tuna.tsinghua.edu.cn\/git\/homebrew\/brew.git"/g' install/install.sh
    HOMEBREW_CORE_GIT_REMOTE=https://mirrors.tuna.tsinghua.edu.cn/git/homebrew/homebrew-core.git bash install/install.sh &&
        git -C "$(brew --repo)" remote set-url origin https://mirrors.tuna.tsinghua.edu.cn/git/homebrew/brew.git &&
        git -C "$(brew --repo homebrew/core)" remote set-url origin https://mirrors.tuna.tsinghua.edu.cn/git/homebrew/homebrew-core.git &&
        git -C "$(brew --repo homebrew/cask)" remote set-url origin https://mirrors.tuna.tsinghua.edu.cn/git/homebrew/homebrew-cask.git 2>/dev/null &&
        git -C "$(brew --repo homebrew/cask-fonts)" remote set-url origin https://mirrors.tuna.tsinghua.edu.cn/git/homebrew/homebrew-cask-fonts.git 2>/dev/null &&
        git -C "$(brew --repo homebrew/cask-drivers)" remote set-url origin https://mirrors.tuna.tsinghua.edu.cn/git/homebrew/homebrew-cask-drivers.git 2>/dev/null &&
        brew update
}

function run_neofetch() {
    if [ ! -x "$tmp_dir/neofetch" ]; then
        curl -o $tmp_dir/neofetch -H 'User-Agent: Chrome' -s https://gitee.com/mirrors/neofetch/raw/master/neofetch && chmod +x $tmp_dir/neofetch 
    fi
    if [ ! -x "$tmp_dir/neofetch" ]; then
        color_red "neofetch 下载失败！"
    else
        $tmp_dir/neofetch
    fi
}

function detect_aliyun_tencentyun() {
    r=$(cat /etc/apt/sources.list | grep -E "aliyun|tencent|tuna｜ustc")
    if [ "$r" = "" ]; then
        return 1
    else
        color_yellow "监测到你当前的镜像源已经是阿里云/腾讯云/清华源/中科大源，我猜你应该不需要再配包管理源了"
        echo -n "$(color_yellow 是否继续配置包管理？[y/N]) "
        read operate
        operate=$(echo $operate | tr A-Z a-z)
        if [[ "$operate" = "y" ]]; then
            return 1
        else
            return 0
        fi
    fi
}

function linux_switch_package() {
    case $unix_release in
    "Kali") # Kali脚本目前只支持x86架构的
        key=$(cat /etc/apt/sources.list | awk '{print $1}' | head -n 1)
        if [ "$key" != "#script" ]; then
            echo "正在备份原 /etc/apt/sources.list ..."
            sudo cp /etc/apt/sources.list /etc/apt/sources.list.old
            a_source="#script generated\ndeb $kali_apt_source kali-rolling main contrib non-free\ndeb-src $kali_apt_source kali-rolling main contrib non-free"
            echo -e $a_source | sudo tee /etc/apt/sources.list
            color_green 成功替换为国内，正在update
        fi
        sudo apt-get update
        ;;
    "Ubuntu")
        key=$(cat /etc/apt/sources.list | awk '{print $1}' | head -n 1)
        if [ "$key" != "#script" ]; then
            detect_aliyun_tencentyun && return
            echo "正在备份原 /etc/apt/sources.list ..."
            sudo cp /etc/apt/sources.list /etc/apt/sources.list.old

            # 判断ubuntu版本和架构
            if [[ "$(arch)" = "x86_64" || "$(arch)" = "i686" ]]; then # 当前是x86架构
                ubuntu_apt_ver=$(lsb_release -c | awk '{print $2}')
                is_ports=""
                ubuntu_apt_source | sudo tee /etc/apt/sources.list
            elif [ "$(arch)" = "aarch64" ]; then
                ubuntu_apt_ver=$(lsb_release -c | awk '{print $2}')
                is_ports="-ports"
                ubuntu_ports_apt_source | sudo tee /etc/apt/sources.list
            else
                color_red "当前架构暂不支持！"
                break
            fi
            color_green 成功替换为国内，正在update
        fi
        sudo apt-get update
        ;;
    "termux")
        sed -i 's@^\(deb.*stable main\)$@#\1\ndeb https://mirrors.tuna.tsinghua.edu.cn/termux/termux-packages-24 stable main@' $PREFIX/etc/apt/sources.list
        sed -i 's@^\(deb.*games stable\)$@#\1\ndeb https://mirrors.tuna.tsinghua.edu.cn/termux/game-packages-24 games stable@' $PREFIX/etc/apt/sources.list.d/game.list
        sed -i 's@^\(deb.*science stable\)$@#\1\ndeb https://mirrors.tuna.tsinghua.edu.cn/termux/science-packages-24 science stable@' $PREFIX/etc/apt/sources.list.d/science.list
        apt update
        ;;
    "CentOS")
        operate_confirm "CentOS 貌似默认会自动根据位置寻找合适的镜像站，不需要手动换源，是否继续？"
        if [ $? != 0 ]; then return; fi
        echo "正在备份原 /etc/yum.repos.d/CentOS-Base.repo"
        sudo cp /etc/yum.repos.d/CentOS-Base.repo /etc/yum.repos.d/CentOS-Base.repo.bak
        ;;
    "Debian")
        key=$(cat /etc/apt/sources.list | awk '{print $1}' | head -n 1)
        if [ "$key" != "#script" ]; then
            detect_aliyun_tencentyun && return
            echo "正在备份原 /etc/apt/sources.list ..."
            sudo cp /etc/apt/sources.list /etc/apt/sources.list.old
            sudo apt install apt-transport-https ca-certificates -y
            # 判断debian版本和架构
            if [[ "$(arch)" = "x86_64" || "$(arch)" = "i686" ]]; then # 当前是x86架构
                ubuntu_apt_ver=$(cat /etc/os-release | grep VERSION_CODENAME | awk -F\= '{print $2}')
                debian_apt_source | sudo tee /etc/apt/sources.list
            elif [ "$(arch)" = "aarch64" ]; then
                ubuntu_apt_ver=$(cat /etc/os-release | grep VERSION_CODENAME | awk -F\= '{print $2}')
                debian_apt_source | sudo tee /etc/apt/sources.list
            else
                color_red "当前架构暂不支持！"
                break
            fi
            color_green 成功替换为国内，正在update
        fi
        sudo apt-get update
        ;;
    "Alpine") 
        sed -i 's/dl-cdn.alpinelinux.org/mirrors.tuna.tsinghua.edu.cn/g' /etc/apk/repositories
        color_green "替换成功！"
        ;;
    *) color_red "不支持的发行版：$unix_release" ;;
    esac
}

function ensure_omz_plugins() {
    local zshrc="$1"
    local desired="$2"
    local marker="${zshrc}.env_starter_tmp"
    local found=0
    local in_plugins=0
    local seen=""
    local line items prefix suffix p item
    local re_open='^[[:space:]]*plugins=\('
    local re_single='^([[:space:]]*plugins=\()([^)]*)(\).*)$'
    local re_close='^[[:space:]]*\)'
    : > "$marker"
    while IFS= read -r line || [ -n "$line" ]; do
        if [ "$found" -eq 0 ] && [[ "$line" =~ $re_open ]]; then
            found=1
            if [[ "$line" =~ $re_single ]]; then
                prefix="${BASH_REMATCH[1]}"
                items="${BASH_REMATCH[2]}"
                suffix="${BASH_REMATCH[3]}"
                for p in $desired; do
                    if [[ " $items " != *" $p "* ]]; then
                        items="${items:+$items }$p"
                    fi
                done
                items="${items#"${items%%[![:space:]]*}"}"
                printf '%s%s%s\n' "$prefix" "$items" "$suffix" >> "$marker"
            else
                printf '%s\n' "$line" >> "$marker"
                in_plugins=1
                seen=""
            fi
            continue
        fi
        if [ "$in_plugins" -eq 1 ]; then
            if [[ "$line" =~ $re_close ]]; then
                for p in $desired; do
                    if [[ " $seen " != *" $p "* ]]; then
                        printf '    %s\n' "$p" >> "$marker"
                    fi
                done
                in_plugins=0
            else
                for item in $line; do
                    case "$item" in
                        \#*) break ;;
                        *) seen="$seen $item" ;;
                    esac
                done
            fi
            printf '%s\n' "$line" >> "$marker"
            continue
        fi
        printf '%s\n' "$line" >> "$marker"
    done < "$zshrc"
    if [ "$found" -eq 0 ]; then
        printf '\nplugins=(%s)\n' "$desired" >> "$marker"
    fi
    mv "$marker" "$zshrc"
}

function install_zsh() {
    local zshrc="$HOME/.zshrc"
    local omz_dir="$HOME/.oh-my-zsh"
    local plugin_dir="$omz_dir/custom/plugins/zsh-autosuggestions"
    local archive_file="$tmp_dir/zsh-autosuggestions.tar.gz"
    local theme_name="daveverwer"
    local plugins_desired="git z sudo"
    local repo_url
    local zsh_path
    local omz_installed=0
    local plugin_installed=0
    local backup

    if ! { install_test git && install_test curl && install_test zsh && install_test vim; }; then
        color_red "依赖安装失败，已中止。"
        return 1
    fi

    zsh_path=$(command -v zsh)

    if [ -d "$omz_dir" ] && [ ! -f "$omz_dir/oh-my-zsh.sh" ]; then
        color_yellow "检测到不完整的 oh-my-zsh 目录，正在重新安装..."
        rm -rf "$omz_dir"
    fi

    if [ ! -d "$omz_dir" ]; then
        color_yellow "正在安装 oh-my-zsh..."
        for repo_url in \
            "https://gitee.com/mirrors/oh-my-zsh.git" \
            "https://github.com/ohmyzsh/ohmyzsh.git"; do
            rm -rf "$omz_dir"
            if GIT_TERMINAL_PROMPT=0 git clone --depth=1 "$repo_url" "$omz_dir" &&
                [ -f "$omz_dir/oh-my-zsh.sh" ]; then
                omz_installed=1
                break
            fi
            color_yellow "从 $repo_url 克隆 oh-my-zsh 失败，尝试下一个源..."
        done
        if [ "$omz_installed" != 1 ]; then
            rm -rf "$omz_dir"
            color_red "oh-my-zsh安装失败！请检查网络或代理后重试。"
            return 1
        fi

        if [ -f "$zshrc" ] || [ -L "$zshrc" ]; then
            backup="$zshrc.pre-oh-my-zsh"
            if [ -e "$backup" ]; then
                backup="$backup.$(date +%Y%m%d%H%M%S)"
            fi
            if ! mv "$zshrc" "$backup"; then
                color_red "备份 $zshrc 失败，已中止。"
                return 1
            fi
            color_yellow "已备份原 .zshrc 到 $backup"
        fi
    fi

    if [ ! -f "$zshrc" ]; then
        if [ -f "$omz_dir/templates/zshrc.zsh-template" ]; then
            if ! cp "$omz_dir/templates/zshrc.zsh-template" "$zshrc"; then
                color_red "创建 .zshrc 失败！"
                return 1
            fi
        else
            cat > "$zshrc" <<'EOF'
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="robbyrussell"
plugins=(git)
source $ZSH/oh-my-zsh.sh
EOF
        fi
    fi

    if ! grep -q 'oh-my-zsh\.sh' "$zshrc"; then
        printf '\nexport ZSH="$HOME/.oh-my-zsh"\nsource $ZSH/oh-my-zsh.sh\n' >> "$zshrc"
    fi

    color_yellow "正在安装 zsh-autosuggestions..."
    if [ ! -f "$plugin_dir/zsh-autosuggestions.zsh" ]; then
        mkdir -p "$omz_dir/custom/plugins"
        for repo_url in \
            "https://github.com/zsh-users/zsh-autosuggestions.git" \
            "https://gitee.com/mirrors/zsh-autosuggestions.git"; do
            rm -rf "$plugin_dir"
            if GIT_TERMINAL_PROMPT=0 git clone --depth=1 "$repo_url" "$plugin_dir" &&
                [ -f "$plugin_dir/zsh-autosuggestions.zsh" ]; then
                plugin_installed=1
                break
            fi
            color_yellow "从 $repo_url 克隆 zsh-autosuggestions 失败，尝试下一个源..."
        done
        if [ "$plugin_installed" != 1 ]; then
            rm -rf "$plugin_dir"
            if curl -fsSL "$tools_url/archive/zsh-autosuggestions.tar.gz" -o "$archive_file" &&
                tar --no-same-owner -zxf "$archive_file" -C "$omz_dir/custom/plugins"; then
                color_yellow "已使用内置离线包安装 zsh-autosuggestions。"
            else
                color_yellow "zsh-autosuggestions 下载失败，已跳过（不影响主题）。"
            fi
        fi
    fi

    if [ -f "$plugin_dir/zsh-autosuggestions.zsh" ]; then
        plugins_desired="$plugins_desired zsh-autosuggestions"
    fi

    color_green "正在更换主题为 $theme_name"
    if grep -qE '^[[:space:]]*ZSH_THEME=' "$zshrc"; then
        if ! { sed -E "s|^[[:space:]]*ZSH_THEME=.*|ZSH_THEME=\"$theme_name\"|" "$zshrc" > "$zshrc.env_starter_tmp" &&
            mv "$zshrc.env_starter_tmp" "$zshrc"; }; then
            color_red "修改 .zshrc 主题失败！"
            return 1
        fi
    else
        printf '\nZSH_THEME="%s"\n' "$theme_name" >> "$zshrc"
    fi

    color_green "正在启用扩展..."
    if ! ensure_omz_plugins "$zshrc" "$plugins_desired"; then
        color_red "修改 .zshrc 插件列表失败！"
        return 1
    fi

    if [ "$SHELL" != "$zsh_path" ]; then
        if [ "$(id -u)" -eq 0 ]; then
            chsh -s "$zsh_path" "$(id -un)" ||
                color_yellow "默认 shell 切换失败，请手动执行：chsh -s $zsh_path"
        elif command -v sudo >/dev/null 2>&1 && sudo -n true >/dev/null 2>&1; then
            sudo chsh -s "$zsh_path" "$(id -un)" ||
                color_yellow "默认 shell 切换失败，请手动执行：sudo chsh -s $zsh_path $(id -un)"
        elif command -v chsh >/dev/null 2>&1 && [ -t 0 ]; then
            chsh -s "$zsh_path" ||
                color_yellow "默认 shell 切换失败，请手动执行：chsh -s $zsh_path"
        else
            color_yellow "当前默认 shell 仍是 $SHELL，请手动执行：chsh -s $zsh_path"
        fi
    fi

    color_green "zsh、oh-my-zsh 和主题 $theme_name 已配置完成！"
    return 0
}

function run_submenu() {
    echo -n -e "\x1b[A"
    list_input "$help_banner" $1 selected
    $2 $selected
    echo -n -e "\x1b[A"
}

function change_theme() {
    theme_color=$(eval echo '$'$1)
}

function exec_case() {
    case $1 in
    "替换包管理的源为国内") linux_switch_package ;;
    "安装zsh和oh-my-zsh并替换主题") install_zsh ;;
    "在线运行neofetch") run_neofetch ;;
    "安装Homebrew并替换为国内源") install_homebrew ;;
    "更换主题")
        er=("red" "green" "blue" "black" "yellow" "magenta" "cyan" "white" "bold" "normal" "dim" "blink" "italic")
        run_submenu er "change_theme"
        ;;
    esac
}

function main() {
    case $unix_s in
    "Linux")
        help_ls=(
            "替换包管理的源为国内"
            "安装zsh和oh-my-zsh并替换主题"
            "安装Homebrew并替换为国内源"
            "在线运行neofetch"
            "更换主题"
            "退出"
        )
        ;;
    "Darwin")
        help_ls=(
            "安装Homebrew并替换为国内源"
            "安装zsh和oh-my-zsh并替换主题"
            "在线运行neofetch"
            "更换主题"
            "退出"
        )
        ;;
    "MINGW64_NT-10.0-19041"|"CYGWIN_NT-10.0")
        help_ls=("在线运行neofetch" "子菜单" "更换主题" "退出")
        ;;
    *)
        color_red "Unknown unix operating system name: "$unix_s
        return 1
    esac
    while true; do
        list_input "$help_banner" help_ls selected ssd
        if [ "$selected" = "退出" ]; then
            return 0
        fi
        exec_case "$selected"
    done
}
#printf '\033[2J' # 这两行用来清屏的
#printf '\033[H'
main
