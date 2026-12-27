# ⌨️ HOTKEYS
`Ctrl+C`                # Stop program
`Ctrl+A` / `Ctrl+E`       # Jump to line start / end
`Ctrl+W`                # Delete word before cursor
`Ctrl+U`                # Erase line before cursor
`Ctrl+L`                # Clear screen completely
`Ctrl+D`                # Exit terminal (blocked)
`Ctrl+R`                # Search command history
`Ctrl+Z`                # Suspend process to background (resume: fg)
`Ctrl+Q`                # Unfreeze terminal (after Ctrl+S pause)
`Tab`                   # Autocomplete
`↑`                     # Previous command

# 📂 NAVIGATION & DIRECTORIES
`pwd`                   # Current directory
`cd PATH`               # Go to directory
`cd ..`                 # Up one level
`cd ~`                  # Home directory
`cd -`                  # Previous directory
`ls -la`                # All files and hidden
`mkdir DIR`             # Create directory
`mkdir -p A/B`          # Create nested directories

# 📄 FILES
`touch FILE`            # Create empty file
`cp SRC DST`            # Copy file
`cp -r SRC DST`         # Copy directory recursively
`mv SRC DST`            # Move or rename
`ln -s SRC DST`         # Create symbolic link
`rm FILE`               # Delete file (permanently)
`rm -rf DIR`            # Force delete directory

# 🗜️ ARCHIVES (TAR / ZIP)
`tar -czvf ARC.tar.gz DIR` # Pack directory into tar.gz
`tar -xzvf ARC.tar.gz`  # Extract tar.gz archive
`unzip ARC.zip -d DIR`  # Extract zip into directory

# 🔒 PERMISSIONS & ACCESS
`chmod +x SCRIPT.sh`    # Make file executable
`chmod 600 KEY.pem`     # Owner-only read
`chown -R USER:GROUP DIR` # Change owner recursively

# 🔍 READING & SEARCH
`cat FILE`              # Print file to screen
`less FILE`             # View with scroll (exit: q)
`head -n 20 FILE`       # Show first 20 lines
`tail -n 20 FILE`       # Show last 20 lines
`tail -f FILE`          # Follow file updates in real time
`grep "err" FILE`       # Find string in file
`grep -ri TEXT`         # Search text across all files recursively

# 🌐 NETWORK (FAST TEST)
`curl ifconfig.me`      # Public IP of node
`hostname -I`           # Local IP of node
`curl -I HOST`          # Check HTTP code (200, 301, 502)
`ping -c 3 1.1.1.1`     # Quick ping: 3 packets
`ss -tulpn`             # Open ports and listening processes

# ⚙️ SYSTEM & SERVICES
`systemctl status SVC`  # Service status
`systemctl restart SVC` # Restart service
`journalctl -u SVC -f`  # Follow service logs live
`df -h`                 # Disk space usage
`free -h`               # RAM and swap usage

# 💡 TRICKS & PIPES
`--help`                # Quick help for command
`sudo !!`               # Repeat last command as root
`!$`                    # Last argument of previous command (mkdir /p -> cd !$)
`CMD1 && CMD2`          # Run 2nd only if 1st succeeds
`CMD1 | CMD2`           # Pipe: pass output to next command
`echo > FILE`           # Overwrite file
`echo >> FILE`          # Append to file

# 🚀 ZOXIDE (Z)
`z ngx`                 # Jump to /etc/nginx
`z log`                 # Jump to /var/log
`z www`                 # Jump to /var/www
`zi`                    # Interactive directory picker with arrows
`z -`                   # Jump back

# 🦇 BAT (CAT)
`bat FILE`              # View with syntax highlighting
`bat -n FILE`           # Line numbers without borders
`bat -r 1:30 FILE`      # Show lines 1 to 30
`bat -A FILE`           # Show hidden spaces and tabs
`curl | bat`            # Highlight JSON from network

# 🔎 FZF
`Ctrl+R`                # Interactive history search
`Ctrl+T`                # Insert file path into command line
`Alt+C`                 # Fuzzy find directory and cd into it
`kill $(fzf)`           # Select process and kill
`micro $(fzf)`          # Select file and open

# ⚡ RIPGREP (RG)
`rg TEXT`               # Search text in directory
`rg -i TEXT`            # Case-insensitive search (A=a)
`rg -t yaml`            # Search in .yaml only
`rg -C 2 ERR`           # Match + 2 lines of context
`rg -l PASS`            # File names only

# 📁 FD (FIND)
`fd NAME`               # Find file by partial name
`fd -e conf`            # Find files by .conf extension
`fd -t d DIR`           # Search directories only
`fd -H NAME`            # Search including hidden files
`fd -e log -X rm`       # Find logs and delete immediately

# 📚 TLDR
`tldr tar`              # Cheatsheet for tar archiving
`tldr iptables`         # Common firewall rules
`tldr docker`           # Essential container commands
`tldr -u`               # Update local cache

# 📝 GLOW
`glow FILE.md`          # Formatted markdown output
`glow -p`               # Paged reading
`glow URL`              # Read documentation from URL

# 🔄 SD (SED)
`sd 'a' 'b' FILE`       # Replace string "a" with "b" in file
`sd '80' '30' FILE`     # Change port in configuration
`sd '\d+' 'X' FILE`     # Regex search and replace

# 🔪 AWK (COLUMN PROCESSING)
`awk '{print $1}'`      # Print 1st column
`awk '{print $NF}'`     # Print last column
`awk -F: '{print $1}'`  # Delimiter :
`awk '$2 > 80'`         # Filter: lines where 2nd column > 80

# 📜 FX
`fx FILE.json`          # Interactive JSON structure viewer
`fx .user.name`         # Extract specific property
`fx Object.keys`        # Show list of root keys

# 🔧 JQ
`jq . FILE.json`        # Format and highlight JSON
`jq -r '.ip' FILE`      # Extract raw string without quotes
`jq 'keys' FILE`        # List root keys

# 📄 YQ
`yq '.' FILE.yaml`      # Format and highlight YAML
`yq '.services' compose.yml` # Extract section from YAML
`yq -o=json FILE.yaml`  # Convert YAML to JSON

# 🔀 DELTA (GIT DIFF)
`git diff | delta`      # Syntax-highlighted git diff
`delta -s A B`          # Compare two files side-by-side
`git config core.pager delta` # Set as default git pager

# ⏱️ VIDDY (WATCH)
`viddy -d CMD`          # Auto-repeat every second with diff highlight
`viddy ps`              # Monitor running containers
`viddy ss`              # Monitor open ports

<!-- specify only the subfolder language on line after `tt hard` as an additional detail (do not show tt-en) -->
# ⌨️ TT (TOUCH TYPING METHOD TRAINER)
`tt`                    # Calm typing without timer
`tt time`               # 30-second speed sprint (tt -t)
`tt hard`               # Hardcore: 80 words in 45s marathon (tt -h)
`tt stat`               # Records table (tt -s)
`Esc`                   # Restart
