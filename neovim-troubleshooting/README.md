# Neovim Troubleshooting Scripts

Troubleshooting and configuration scripts for common development issues with Neovim.

## Structure

```
~/Projects/own/dev-toolkit/neovim-troubleshooting/
├── README.md                    # This file
├── fix-ruby-lsp.sh             # Fix for ruby-lsp issues
└── examples/                    # Usage examples
```

---

## Ruby LSP - Version Mismatch Error

### Problem

The ruby-lsp fails to start in Neovim with error:

```
Your Ruby version is 3.3.4, but your Gemfile specified 3.4.3
(Bundler::RubyVersionMismatch)
```

### Quick Solution

```bash
# 1. Navigate to the Ruby project
cd /path/to/your/ruby/project

# 2. Run the fix script
bash ~/Projects/own/dev-toolkit/neovim-troubleshooting/fix-ruby-lsp.sh

# 3. Restart Neovim
nvim .
```

### What the script does

1. **Detects your version manager** (mise, asdf, or rbenv)
2. **Clears the corrupted cache** (`rm -rf .ruby-lsp/`)
3. **Creates a wrapper script** that forces the correct PATH
4. **Configures Neovim** to use the wrapper
5. **Creates .gitignore** for the LSP cache
6. **Backs up** existing configurations

### Example Output

```
╔════════════════════════════════════════════════════════════╗
║     Ruby LSP Fix for Neovim + Version Managers           ║
║     (mise / asdf / rbenv)                                 ║
╚════════════════════════════════════════════════════════════╝

🔧 Detected version manager: mise

📁 Project: kotei-api
📂 Path: /Users/user/Companies/kotei/kotei-api

📌 Expected Ruby version (from Gemfile): 3.4.3
📌 Current Ruby version: 3.4.3
📌 Ruby path: /Users/user/.local/share/mise/installs/ruby/3.4.3/bin/ruby

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Step 1: Cleaning ruby-lsp cache...
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
✅ Removed .ruby-lsp directory

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
Step 2: Creating ruby-lsp wrapper script...
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
✅ Created wrapper: /Users/user/.local/bin/ruby-lsp-wrapper
   Using: mise
```

---

## Root Cause

### Important: It's NOT the version manager's fault!

This problem happens with **ALL** version managers (mise, asdf, rbenv, rvm).

### Why it happens

The ruby-lsp creates a "composed bundle" (isolated bundle) in `.ruby-lsp/`:

```
.ruby-lsp/
├── Gemfile          # Generated Gemfile based on project
├── Gemfile.lock     # Lock with HARDCODED PATHS to Ruby
└── ...
```

**The problem:**

1. Ruby LSP creates the cache on first execution
2. Ruby paths get hardcoded in Gemfile.lock
3. Neovim executes the LSP in a subprocess without full shell context
4. The version manager may use the global version instead of the project's
5. The cache becomes outdated

### Evidence from other managers:

**This same problem happens with:**

#### mise (rtx):
- Issues: "ruby-lsp version mismatch with mise"
- Cause: subprocess without correct PWD detection

#### asdf:
- Issues: "ruby-lsp picks wrong Ruby version with asdf"
- Cause: subprocess without .tool-versions context

#### rbenv:
- Issues: "LSP using global Ruby instead of project Ruby"
- Cause: subprocess without .ruby-version detection

#### rvm:
- Issues: "ruby-lsp doesn't work with rvm"
- Cause: **WORST!** RVM uses shell functions that don't work in subprocesses

### Why the solution works:

The wrapper script:
1. **Detects the project directory** (PWD where it was executed)
2. **Uses the version manager** to get the correct Ruby
3. **Forces the PATH** with the correct bin directory
4. **Executes ruby-lsp** with the correct Ruby already in PATH

Works for **any project** and **any Ruby version**!

---

## Important Concepts

### Version Managers

#### mise (recommended - most modern)
```bash
# Advantages:
✅ Faster (written in Rust)
✅ Multi-language (Ruby, Node, Python, Go...)
✅ Compatible with asdf plugins
✅ Actively maintained (2023+)

# Install version:
mise install ruby@3.4.3

# Use in project:
mise use ruby@3.4.3

# Verify:
mise current
```

#### asdf (popular alternative)
```bash
# Advantages:
✅ Multi-language (via plugins)
✅ Large community
✅ Stable

# Disadvantages:
⚠️ Slower (shell scripts)

# Use:
asdf install ruby 3.4.3
asdf local ruby 3.4.3
```

#### rbenv (Ruby only)
```bash
# Advantages:
✅ Simple and focused
✅ Lightweight

# Disadvantages:
❌ Only works with Ruby
⚠️ Shell scripts (slower)

# Use:
rbenv install 3.4.3
rbenv local 3.4.3
```

#### rvm (legacy - NOT recommended)
```bash
# Disadvantages:
❌ Uses shell functions (problematic)
❌ Doesn't work well with Neovim LSP
❌ Slower
❌ Community migrating to asdf/mise

# If possible, migrate to mise or asdf!
```

### ruby-lsp

Language Server Protocol for Ruby:

- Autocomplete
- Go to definition
- Diagnostics
- Formatting
- Code actions

**Composed Bundle:** Isolated bundle to not interfere with the project, but can cause version issues.

### LazyVim

Neovim distribution with pre-configured setup:

- Plugins: `~/.config/nvim/lua/plugins/*.lua`
- Automatically loads all `.lua` from the folder

---

## Troubleshooting

### Check Ruby version

```bash
ruby --version
# Should show the Gemfile version
```

### Check version manager

```bash
# mise:
mise current

# asdf:
asdf current ruby

# rbenv:
rbenv version
```

### Test the wrapper manually

```bash
cd /path/to/project
~/.local/bin/ruby-lsp-wrapper --version

# Should show:
# [ruby-lsp-wrapper] PWD: /path/to/project
# [ruby-lsp-wrapper] RUBY_BIN_DIR: /path/to/ruby/X.X.X/bin
# [ruby-lsp-wrapper] Ruby version: ruby X.X.X
# 0.26.5
```

### View LSP logs in Neovim

```vim
:LspLog
```

### Verify LSP is attached

```vim
:LspInfo
```

Should show:
```
Client: ruby_lsp (id 1, bufnr: [1])
  autostart: true
  attached to: 1 buffer
```

### Clear complete Neovim cache

```bash
# Remove LazyVim state and lock
rm -rf ~/.local/state/nvim
rm -rf ~/.local/share/nvim/lazy-lock.json

# Remove ruby-lsp cache from all projects
find ~ -name ".ruby-lsp" -type d -exec rm -rf {} +

# Restart plugins from scratch
nvim
```

### Reinstall ruby-lsp gem

```bash
gem uninstall ruby-lsp
gem install ruby-lsp
```

---

## When to Run the Fix

Run whenever:

- ✅ You change the project's Ruby version
- ✅ The LSP stops working with version error
- ✅ After cloning the project on a new machine
- ✅ After installing/updating the version manager
- ✅ After installing/updating the ruby-lsp gem
- ✅ When migrating between managers (rvm → asdf → mise)

---

## Prevention

### Best practices

1. **Always start Neovim from the project directory:**
   ```bash
   cd /path/to/project
   nvim .
   ```

2. **Keep the version manager configured in the shell:**

   For Fish shell (`~/.config/fish/config.fish`):
   ```fish
   # mise:
   mise activate fish | source

   # asdf:
   source ~/.asdf/asdf.fish

   # rbenv:
   status --is-interactive; and rbenv init - fish | source
   ```

   For Zsh (`~/.zshrc`):
   ```bash
   # mise:
   eval "$(mise activate zsh)"

   # asdf:
   . "$HOME/.asdf/asdf.sh"

   # rbenv:
   eval "$(rbenv init - zsh)"
   ```

   For Bash (`~/.bashrc`):
   ```bash
   # mise:
   eval "$(mise activate bash)"

   # asdf:
   . "$HOME/.asdf/asdf.sh"

   # rbenv:
   eval "$(rbenv init - bash)"
   ```

3. **Check version before opening the editor:**
   ```bash
   ruby --version
   nvim .
   ```

4. **Use .tool-versions or .ruby-version in ALL projects:**
   ```bash
   # mise/asdf:
   echo "ruby 3.4.3" > .tool-versions

   # rbenv:
   echo "3.4.3" > .ruby-version
   ```

---

## Sharing with the Team

If another developer has the same problem:

1. Share this folder: `~/Projects/own/dev-toolkit/`
2. Run the fix script
3. Ensure the version manager is configured in the shell

---

## Files Created by the Script

### ~/.local/bin/ruby-lsp-wrapper (mise)

```bash
#!/usr/bin/env bash
# Ruby LSP Wrapper for Neovim + mise

# Get the correct Ruby bin path from mise for the current directory
RUBY_BIN_DIR=$(mise x -- ruby -e 'puts RbConfig::CONFIG["bindir"]')

# Prepend the correct Ruby bin directory to PATH
export PATH="$RUBY_BIN_DIR:$PATH"

# Execute ruby-lsp with the correct Ruby in PATH
exec ruby-lsp "$@"
```

### ~/.config/nvim/lua/plugins/ruby-lsp.lua

```lua
return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        ruby_lsp = {
          cmd = { vim.fn.expand("~/.local/bin/ruby-lsp-wrapper") },
        },
      },
    },
  },
}
```

### .ruby-lsp/.gitignore (in the project)

```
*
```

Prevents committing the LSP cache.

---

## Useful References

- [ruby-lsp Documentation](https://shopify.github.io/ruby-lsp/)
- [mise Documentation](https://mise.jdx.dev/)
- [asdf Documentation](https://asdf-vm.com/)
- [rbenv Documentation](https://github.com/rbenv/rbenv)
- [LazyVim LSP Configuration](https://www.lazyvim.org/plugins/lsp)
- [Neovim LSP Config](https://github.com/neovim/nvim-lspconfig)

---

## Support

If the problem persists after running the script:

1. Check the logs: `:LspLog` in Neovim
2. Test the wrapper: `~/.local/bin/ruby-lsp-wrapper --version`
3. Confirm Ruby version: `ruby --version`
4. Check the manager: `mise doctor` / `asdf current` / `rbenv version`
5. Check Neovim PATH: `:lua print(vim.env.PATH)`

---

## Migrating from RVM to mise/asdf

If you use RVM and have LSP problems, consider migrating:

### Why migrate:

- ✅ RVM uses shell functions (doesn't work well with subprocesses)
- ✅ mise/asdf are faster
- ✅ mise/asdf have better compatibility with modern tools
- ✅ Ruby community is migrating

### How to migrate:

```bash
# 1. List RVM versions:
rvm list

# 2. Install mise or asdf:
# mise:
brew install mise

# asdf:
brew install asdf

# 3. Install the same versions:
mise install ruby@3.4.3
# or
asdf plugin add ruby
asdf install ruby 3.4.3

# 4. Remove RVM (optional):
rvm implode

# 5. Update shell config:
# Remove RVM from ~/.bashrc or ~/.zshrc
# Add mise or asdf

# 6. Run this script in each project:
bash ~/Projects/own/dev-toolkit/neovim-troubleshooting/fix-ruby-lsp.sh
```

---

**Last updated:** 2026-01-29
**Author:** Marivaldo Cavalheiro
**Version:** 2.0.0 (Multi version manager support)
