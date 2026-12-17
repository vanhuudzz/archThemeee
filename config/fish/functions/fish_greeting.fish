function fish_greeting
    echo -ne '\x1b[38;5;16m'  # Set colour to primary
    echo '      __  __               ___              __  '
    echo '     / / / /_  ____  __   /   |  _____ ____/ /_ '
    echo '    / /_/ / / / / / / /  / /| | / ___/ ___/ __ \ '
    echo '   / __  / /_/ / /_/ /  / ___ |/ /  / /__/ / / /'
    echo '  /_/ /_/\__,_/\__,_/  /_/  |_/_/   \___/_/ /_/ '
    set_color normal
    command -v fastfetch &> /dev/null && fastfetch --key-padding-left 5
end
