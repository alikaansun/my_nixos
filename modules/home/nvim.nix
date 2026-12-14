{
  flake.homeModules.nvim =
    {
      inputs,
      pkgs,
      lib,
      config,
      hostname,
      ...
    }:
    let
      dotfilesFlake = "${config.home.homeDirectory}/.dotfiles";
      systemAttr = if pkgs.stdenv.isDarwin then "darwinConfigurations" else "nixosConfigurations";
      flakeRef = "(builtins.getFlake \"${dotfilesFlake}\")";

      borderGreen = "#89D185";

      nextnanoPlugin = pkgs.callPackage inputs.nextnano-nvim { };

      pythonExtraPaths = [
        "${config.home.homeDirectory}/Documents/Repos/rf_analyzer/src"
        "${config.home.homeDirectory}/Documents/Repos/Imodulator/src"
      ];

      # Keymap builders: `key` defaults to normal-mode + silent; `keyM` takes
      # explicit mode(s) for visual/terminal binds.
      keyM = mode: k: action: desc: {
        inherit mode action desc;
        key = k;
        silent = true;
      };
      key = keyM "n";

      # <leader>b<N> jumps to the Nth buffer in the bufferline.
      bufferKeys = builtins.genList (
        i:
        key "<leader>b${toString (i + 1)}" "<cmd>BufferLineGoToBuffer ${toString (i + 1)}<cr>"
          "Go to buffer ${toString (i + 1)}"
      ) 9;

      # <C-h/j/k/l> window navigation; mode "t" makes it work from inside
      # terminal buffers (toggleterm, Claude) without <C-\><C-n>.
      windowNavKeys =
        builtins.map (dir: keyM [ "n" "t" ] "<C-${dir}>" "<cmd>wincmd ${dir}<cr>" "Window ${dir}")
          [
            "h"
            "j"
            "k"
            "l"
          ];

      # Fold group under <leader>c: each suffix mirrors the native z-command
      # (swap `z` for `<leader>c`).
      foldKeys = builtins.map ({ s, desc }: key "<leader>c${s}" "z${s}" desc) [
        {
          s = "a";
          desc = "Toggle fold under cursor";
        }
        {
          s = "c";
          desc = "Close fold under cursor";
        }
        {
          s = "o";
          desc = "Open fold under cursor";
        }
        {
          s = "M";
          desc = "Close all folds";
        }
        {
          s = "R";
          desc = "Open all folds";
        }
        {
          s = "m";
          desc = "Fold more (one level)";
        }
        {
          s = "r";
          desc = "Fold less (one level)";
        }
        {
          s = "j";
          desc = "Jump to next fold";
        }
        {
          s = "k";
          desc = "Jump to previous fold";
        }
      ];

      nvimKeymaps =
        bufferKeys
        ++ [
          (key "<leader>bx" "<cmd>lua Snacks.bufdelete()<cr>" "Close buffer")
          (key "<leader>bt" "<cmd>enew<cr>" "New buffer")
          (key "<C-PageDown>" "<cmd>BufferLineCycleNext<cr>" "Next buffer")
          (key "<C-PageUp>" "<cmd>BufferLineCyclePrev<cr>" "Previous buffer")
        ]
        ++ windowNavKeys
        ++ [
          (key "<leader>wv" "<cmd>vsplit<cr>" "Split window vertically")
          (key "<leader>w-" "<cmd>split<cr>" "Split window horizontally")
          (key "<leader>wc" "<cmd>close<cr>" "Close split (keep buffer)")
          (key "<leader>wo" "<cmd>only<cr>" "Close other splits")
          (key "<leader>w=" "<cmd>wincmd =<cr>" "Equalize split sizes")
          (key "<leader>lf" "<cmd>lua require('conform').format({ async = true, lsp_fallback = true })<cr>"
            "Format buffer"
          )
        ]
        ++ foldKeys
        ++ [
          # Mirror Neovim's built-in gc/gcc comment toggle; noremap = false so
          # the RHS resolves to the native comment operator.
          ((key "<leader>gc" "gcc" "Toggle comment on line") // { noremap = false; })
          ((keyM "v" "<leader>gc" "gc" "Toggle comment on selection") // { noremap = false; })
          (key "<leader>tp" "<cmd>TypstPreviewToggle<cr>" "Toggle Typst preview")
          (key "<leader>?" "<cmd>Telescope keymaps<cr>" "Search keymaps")
          (key "<leader>e" "<cmd>lua Snacks.explorer()<cr>" "Toggle file tree")
          (key "<leader>o" "<cmd>Outline<cr>" "Toggle symbol outline")
          (key "<leader>yp" "<cmd>let @\" = expand('%:p')<cr>" "Yank absolute file path")
          (key "<leader>yr" "<cmd>let @\" = expand('%:.')<cr>" "Yank relative file path")
          (keyM "v" "<leader>yy" "y" "Yank selection")
          (key "<leader>yy" "yy" "Yank line")
          (key "<leader>ya" "<cmd>%y<cr>" "Yank whole file")
          (key "<leader>ycp" "<cmd>let @+ = expand('%:p')<cr>" "Yank absolute file path to clipboard")
          (key "<leader>ycr" "<cmd>let @+ = expand('%:.')<cr>" "Yank relative file path to clipboard")
          (keyM "v" "<leader>ycy" "\"+y" "Yank selection to clipboard")
          (key "<leader>ycy" "\"+yy" "Yank line to clipboard")
          (key "<leader>yca" "<cmd>%y+<cr>" "Yank whole file to clipboard")
          (keyM [ "n" "v" ] "<leader>p" "\"+p" "Paste from clipboard")
          (key "<A-Down>" "<cmd>m .+1<cr>==" "Move line down")
          (key "<A-Up>" "<cmd>m .-2<cr>==" "Move line up")
          (keyM "v" "<A-Down>" ":m '>+1<cr>gv=gv" "Move selection down")
          (keyM "v" "<A-Up>" ":m '<-2<cr>gv=gv" "Move selection up")
          (key "<C-o>" "<Nop>" "Disabled (jumplist back)")
        ];
    in
    {
      imports = [ inputs.nvf.homeModules.default ];

      home.packages = with pkgs; [
        tree-sitter
        imagemagick
        ghostscript
        ripgrep
        fd
        mermaid-cli
        trash-cli
        python3Packages.pylatexenc
      ];

      programs.nvf = {

        enable = true;
        settings = {
          ##################
          vim = {
            # --- 1. Core & Globals ---
            viAlias = true;
            vimAlias = true;
            lineNumberMode = "number";

            # Set Space as the leader key
            globals = {
              mapleader = " ";
              maplocalleader = " ";
            };
            options = {
              smartindent = false;
              autoindent = false;
              # Treesitter-driven folds so <leader>c can collapse functions.
              foldmethod = "expr";
              foldexpr = "v:lua.vim.treesitter.foldexpr()";
              # Open all folds when a file loads (nothing collapsed until asked)
              foldlevel = 99;
              foldlevelstart = 99;
            };
            # --- 2. UI & Theming ---
            theme = {
              enable = false;
              # name = "gruvbox";
              # style = "dark";
            };

            ui = {
              colorizer.enable = true; # Highlight color codes (e.g., #FFFFFF)
              borders = {
                enable = true;
                plugins = {
                  lsp-signature.enable = true;
                };
              };
            };

            statusline.lualine = {
              enable = true;
              # laststatus=3: horizontal splits (e.g. toggleterm) then get a
              # WinSeparator line instead of the upper window's statusline.
              setupOpts.options.globalstatus = true;
              # mkOptionDefault so this appends to nvf's default section
              # (LSP name, diagnostics) instead of replacing it.
              # ponytail: wordcount() counts markup tokens (\cite{..}, #set, ##)
              # as words; use texcount / a typst query if an exact count matters.
              setupOpts.sections.lualine_x = lib.mkOptionDefault (
                lib.mkAfter [
                  (lib.generators.mkLuaInline ''
                    {
                      function()
                        local wc = vim.fn.wordcount()
                        return (wc.visual_words or wc.words) .. " words"
                      end,
                      cond = function()
                        return vim.tbl_contains({ "markdown", "tex", "plaintex", "typst", "text" }, vim.bo.filetype)
                      end,
                    }
                  '')
                ]
              );
            };

            mini.icons.enable = true;

            # Show open buffers as tabs for easy switching in the same session
            tabline.nvimBufferline = {
              enable = true;
              setupOpts.options.diagnostics = false;
            };

            extraPlugins = {
              vscode-nvim = {
                package = pkgs.vimPlugins.vscode-nvim;
                setup = ''
                  require("vscode").setup({
                    transparent = false,
                    color_overrides = { vscFront = "#CCCCCC" },
                  })
                  require("vscode").load()
                  vim.api.nvim_set_hl(0, "WinSeparator", { fg = "${borderGreen}" })
                  vim.api.nvim_set_hl(0, "FloatBorder", { fg = "${borderGreen}" })
                '';
              };
              cmp-omni = {
                package = pkgs.vimPlugins.cmp-omni;
                setup = ''
                  vim.api.nvim_create_autocmd("FileType", {
                    pattern = "nextnano",
                    callback = function()
                      require("cmp").setup.buffer({
                        sources = { { name = "omni" }, { name = "path" } },
                      })
                    end,
                  })
                '';
              };
              nvim-surround = {
                package = pkgs.vimPlugins.nvim-surround;
                setup = "require('nvim-surround').setup()";
              };
              smear-cursor = {
                package = pkgs.vimPlugins.smear-cursor-nvim;
                setup = ''
                  require("smear_cursor").setup({
                    cursor_color = "#AEAFAD",
                    stiffness = 0.8,
                    trailing_stiffness = 0.6,
                    stiffness_insert_mode = 0.9,
                    trailing_stiffness_insert_mode = 0.7,
                    distance_stop_animating = 0.5,
                  })
                '';
              };
              snacks-nvim = {
                # Placement:update() hides an image once its buffer leaves every
                # window but never calls show() when it returns, so switching
                # back to an image buffer renders empty placeholders.
                package = pkgs.vimPlugins.snacks-nvim.overrideAttrs (old: {
                  postPatch = (old.postPatch or "") + ''
                    substituteInPlace lua/snacks/image/placement.lua --replace-fail \
                      ${lib.escapeShellArg "    self:hide()\n    return\n  end\n  self.img:place(self)"} \
                      ${lib.escapeShellArg "    self:hide()\n    return\n  end\n  if self.hidden then\n    return self:show()\n  end\n  self.img:place(self)"}
                    # snacks only queries \includegraphics; nvf's treesitter.queries
                    # can't register the "images" query type.
                    printf '%s\n' '(svg_include (_ (path) @image.src)) @image' >> queries/latex/images.scm
                    # PNGs skip magick and go to the terminal at full size; herdr
                    # drops decoded frames over 32 MiB, so large figures render
                    # blank. Run them through the cached `-scale 1920x1080>` step too.
                    substituteInPlace lua/snacks/image/convert.lua --replace-fail \
                      ${lib.escapeShellArg "  while self:ft() ~= \"png\" do"} \
                      ${lib.escapeShellArg "  if self:ft() == \"png\" then\n    self:_resolve(\"convert\")\n  end\n  while self:ft() ~= \"png\" do"}
                    # The conversion cache is keyed on path only, so regenerated
                    # figures kept showing their first conversion.
                    substituteInPlace lua/snacks/image/convert.lua --replace-fail \
                      ${lib.escapeShellArg "vim.fn.sha256(self.opts.src .. self.page)"} \
                      ${lib.escapeShellArg "vim.fn.sha256(self.opts.src .. self.page .. ((uv.fs_stat(self.opts.src) or {}).mtime or { sec = 0 }).sec)"}
                  '';
                });
                setup = ''
                  require("snacks").setup({
                    image = {
                      enabled = true,
                      math = { enabled = false },
                      doc = { inline = false },
                      img_dirs = { "img", "images", "assets", "figures", "figs", "fig" },
                      -- \includegraphics/\includesvg may omit the extension and be
                      -- relative to the vimtex root rather than the current file.
                      resolve = function(file, src)
                        if not file:match("%.tex$") then
                          return nil
                        end
                        local vt = vim.b[vim.fn.bufnr(file)].vimtex
                        local exts = vim.fn.fnamemodify(src, ":e") == "" and { ".pdf", ".png", ".jpg", ".jpeg", ".eps", ".svg" } or { "" }
                        local dirs = { "", unpack(Snacks.image.config.img_dirs) }
                        for _, root in ipairs({ vim.fs.dirname(file), vt and vt.root or nil }) do
                          for _, dir in ipairs(dirs) do
                            for _, ext in ipairs(exts) do
                              local f = vim.fs.joinpath(root, dir, src .. ext)
                              if vim.uv.fs_stat(f) then
                                return f
                              end
                            end
                          end
                        end
                      end,
                    },
                    explorer = { enabled = true },
                    picker = {
                      enabled = true,
                      sources = {
                        explorer = { hidden = true, ignored = true },
                      },
                    },
                    indent = { enabled = true },
                    notifier = { enabled = true },
                    scroll = { enabled = true },
                    statuscolumn = { enabled = true },
                    dashboard = {
                      enabled = true,
                      sections = {
                        { section = "header" },
                        { section = "keys", gap = 1 },
                        { icon = " ", title = "Recent Files", section = "recent_files", indent = 2, padding = { 2, 2 } },
                        { icon = " ", title = "Projects", section = "projects", indent = 2, padding = 2 },
                      },
                    },
                  })
                '';
              };
              vimtex = {
                # Compile/view via latexmk. vimtex finds the main file itself
                # (multi-file projects, `%! TEX root = main.tex`) and honours a
                # project's .latexmkrc or `%! TEX program = xelatex` line.
                package = pkgs.vimPlugins.vimtex;
                setup = ''
                  -- maplocalleader is Space too, so vimtex's \l* defaults would
                  -- collide with the LSP <leader>l* binds; curated set below.
                  vim.g.vimtex_mappings_enabled = 0
                  -- Treesitter has no latex parser here (see languages.tex),
                  -- so vimtex supplies the folds: sections, environments,
                  -- preamble. foldlevelstart=99 keeps them open on load.
                  vim.g.vimtex_fold_enabled = 1
                  -- gq rewraps through vimtex, which skips comments and math.
                  -- A line starting with a command keeps its own line, except
                  -- inline text commands, which are joined like words. \caption,
                  -- \item and \keywords start a block that runs on to the next.
                  local inline = [[text\a*|emph|cite\a*|%(eq|fig|auto|c|C)?ref|SI|si|num|qty|footnote|url|href]]
                  vim.g.vimtex_format_enabled = 1
                  vim.g.vimtex_format_border_begin = [[\v^\s*%(\\%(%(]] .. inline .. [[)>)@!\a+|%(\\\[|\$\$)\s*$)]]
                  vim.g.vimtex_format_border_end = [[\v\\%(\\\*?|clear%(double)?page|linebreak|new%(line|page)|pagebreak|%(begin|end)\{[^}]*\})\s*$|^\s*%(\\\]|\$\$)\s*$|^\s*\\%(%(caption|keywords|item|]] .. inline .. [[)>)@!\a+.*$]]
                  vim.g.vimtex_quickfix_mode = 2 -- open on errors, keep focus
                  vim.g.vimtex_quickfix_open_on_warning = 0
                  ${lib.optionalString pkgs.stdenv.isLinux ''
                    vim.g.vimtex_view_general_viewer = "okular"
                    vim.g.vimtex_view_general_options = "--unique file:@pdf\\#src:@line@tex"
                  ''}
                  vim.api.nvim_create_autocmd("FileType", {
                    pattern = "tex",
                    callback = function(ev)
                      -- The latex parser is installed only so snacks can find
                      -- figures; undo nvf's treesitter.start so vimtex keeps
                      -- highlighting (stop() re-runs the regex syntax).
                      vim.schedule(function()
                        pcall(vim.treesitter.stop, ev.buf)
                      end)
                    end,
                  })
                  vim.api.nvim_create_autocmd("FileType", {
                    pattern = { "tex", "plaintex", "bib" },
                    callback = function(ev)
                      local function map(lhs, cmd, desc)
                        vim.keymap.set("n", lhs, "<cmd>" .. cmd .. "<cr>", { buffer = ev.buf, silent = true, desc = desc })
                      end
                      vim.opt_local.textwidth = 90
                      -- latexindent afterwards: vimtex's own re-indent dedents a
                      -- wrapped line that closes a brace, e.g. the end of \caption{}.
                      local function rewrap(keys)
                        return function()
                          vim.cmd("normal! " .. keys)
                          require("conform").format({ async = true, lsp_fallback = true })
                        end
                      end
                      vim.keymap.set("n", "<leader>lq", rewrap("gqip"), { buffer = ev.buf, desc = "LaTeX: rewrap paragraph" })
                      vim.keymap.set("x", "<leader>lq", rewrap("gq"), { buffer = ev.buf, desc = "LaTeX: rewrap selection" })
                      map("<leader>lc", "VimtexCompile", "LaTeX: toggle continuous compile")
                      map("<leader>lC", "VimtexCompileSS", "LaTeX: compile once")
                      map("<leader>lk", "VimtexStop", "LaTeX: stop compiler")
                      map("<leader>lv", "VimtexView", "LaTeX: view PDF at cursor")
                      map("<leader>lE", "VimtexErrors", "LaTeX: error list")
                      -- VimtexCompileOutput only opens/focuses the latexmk log
                      -- split; close it if it is already showing instead.
                      vim.keymap.set("n", "<leader>lo", function()
                        local out = vim.fn.eval('get(get(get(b:, "vimtex", {}), "compiler", {}), "output", "")')
                        if out ~= "" then
                          -- resolve(): on macOS the log lives under /var (a symlink to
                          -- /private/var) and buffer names come back resolved.
                          out = vim.fn.resolve(vim.fn.fnamemodify(out, ":p"))
                          for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
                            local name = vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(win))
                            if name ~= "" and vim.fn.resolve(name) == out then
                              vim.api.nvim_win_close(win, false)
                              return
                            end
                          end
                        end
                        vim.cmd("VimtexCompileOutput")
                        vim.cmd("wincmd p") -- stay in the .tex buffer
                      end, { buffer = ev.buf, silent = true, desc = "LaTeX: toggle compiler output" })
                      map("<leader>lx", "VimtexClean", "LaTeX: clean aux files")
                      map("<leader>lT", "VimtexTocToggle", "LaTeX: table of contents")
                      map("<leader>li", "VimtexInfo", "LaTeX: project info")
                    end,
                  })
                '';
              };
              csvview-nvim = {
                package = pkgs.vimPlugins.csvview-nvim;
                setup = "require('csvview').setup()";
              };
              render-markdown-nvim = {
                package = pkgs.vimPlugins.render-markdown-nvim;
                setup = "require('render-markdown').setup()";
              };
              jupynvim = {
                # vim.lsp.start takes bufnr/reuse_client in its 2nd (opts) arg;
                # upstream passes them in config, where they're ignored, so every
                # notebook after the first reuses the first one's kernel-completion
                # client and completes against that notebook's buffer and kernel.
                package = pkgs.vimPlugins.jupynvim.overrideAttrs (old: {
                  postPatch = (old.postPatch or "") + ''
                    substituteInPlace lua/jupynvim/lsp/kernel.lua --replace-fail \
                      ${lib.escapeShellArg "    reuse_client = function() return false end,"} \
                      ${lib.escapeShellArg "  }, {\n    bufnr = buf,\n    reuse_client = function(c) return c.name == \"jupynvim_kernel\" and c.attached_buffers[buf] ~= nil end,"}
                  '';
                });
                setup = "require('jupynvim').setup({})";
              };
              nextnano-nvim = {
                package = nextnanoPlugin;
              };
              outline-nvim = {
                package = pkgs.vimPlugins.outline-nvim;
                # No per-filetype fold depth upstream, but it is read live on every
                # render; registered before setup() so it runs ahead of outline's
                # own BufEnter refresh. false = nothing folded (all subsections).
                setup = ''
                  vim.api.nvim_create_autocmd({ "BufEnter", "FileType" }, {
                    callback = function()
                      if vim.bo.buftype == "" then
                        require("outline.config").o.symbol_folding.autofold_depth = vim.bo.filetype ~= "tex" and 1
                      end
                    end,
                  })
                  require('outline').setup()
                '';
              };
            };

            luaConfigRC = {
              fileTypes = ''
                vim.filetype.add {
                  extension = {
                    dat = "csv",
                    pyxs = "python",
                  }
                }
              '';

              nixIndentFix = ''
                vim.api.nvim_create_autocmd("FileType", {
                  pattern = "nix",
                  callback = function()
                    vim.opt_local.indentexpr = ""
                    vim.opt_local.autoindent = true
                  end,
                })
              '';
              autoSave = ''
                vim.api.nvim_create_autocmd({ "FocusLost", "BufLeave", "WinLeave" }, {
                  command = "silent! wall",
                })
              '';
            };

            # --- 3. Navigation & Terminal ---
            telescope = {
              enable = true; # Fuzzy finder for files, ripgrep, etc.
              # Replaces nvf's default list, so its entries are repeated here.
              setupOpts.defaults.file_ignore_patterns = [
                "node_modules"
                "%.git/"
                "dist/"
                "build/"
                "target/"
                "graft/"
              ];
              setupOpts.pickers.find_files = {
                hidden = false;
                no_ignore = true;
              };
            };

            terminal.toggleterm = {
              enable = true;
              lazygit.enable = true;
              mappings = {
                open = "<c-t>";
              };
              setupOpts = {
                shade_terminals = false;
                # Otherwise toggleterm reopens in whatever mode the terminal was left in.
                persist_mode = false;
              };
            };

            # --- 4. Utilities & Git ---
            binds.whichKey = {
              enable = true; # Keybind helper popups
              register."<leader>y" = "Yank";
              register."<leader>yc" = "Copy to clipboard";
            };
            git = {
              enable = true;
              # Conflicts are resolved in lazygit; dropping git-conflict also
              # frees the <leader>gc prefix for the comment toggle.
              git-conflict.enable = false;
            };

            # --- 5. LSP, Autocomplete & Core Language Features ---
            autocomplete.nvim-cmp = {
              enable = true;
              # Drop cmp-buffer: it suggests any token in the buffer (numbers,
              # words inside strings/comments) with no syntax awareness.
              # Keep completion LSP-driven, like VSCode.
              setupOpts.sources = lib.mkForce (
                map (name: { inherit name; }) [
                  "nvim_lsp"
                  "path"
                ]
              );
            };

            treesitter = {
              enable = true;
              indent.enable = true;
              # Upstream nix injections already cover script/pre*/post*, the
              # write*Script builders, and a `# <lang>` comment above a string.
              # These add the attribute names this config embeds code in.
              queries = [
                {
                  type = "injections";
                  filetypes = [ "nix" ];
                  loadtype = "extends";
                  query = ''
                    (binding attrpath: (attrpath (identifier) @_p)
                      expression: (_ (string_fragment) @injection.content)
                      (#eq? @_p "setup")
                      (#set! injection.language "lua") (#set! injection.combined))

                    (binding attrpath: (attrpath (identifier) @_p)
                      expression: (attrset_expression (binding_set (binding
                        expression: (_ (string_fragment) @injection.content))))
                      (#eq? @_p "luaConfigRC")
                      (#set! injection.language "lua"))

                    (apply_expression
                      function: [
                        (variable_expression name: (identifier) @_f)
                        (select_expression attrpath: (attrpath attr: (identifier) @_f .))
                      ]
                      argument: (_ (string_fragment) @injection.content)
                      (#eq? @_f "mkLuaInline")
                      (#set! injection.language "lua"))

                    (binding attrpath: (attrpath (identifier) @_p)
                      expression: (_ (string_fragment) @injection.content)
                      (#any-of? @_p "initContent" "config" "text")
                      (#set! injection.language "bash") (#set! injection.combined))
                  '';
                }
              ];
              grammars =
                with pkgs.vimPlugins.nvim-treesitter.builtGrammars;
                [
                  css
                  html
                  latex
                  javascript
                  markdown
                  markdown_inline
                  scss
                  svelte
                  tsx
                  typst
                  vue
                  regex
                  yaml
                ]
                ++ [
                  pkgs.tree-sitter-grammars.tree-sitter-norg
                ];
            };

            lsp = {
              enable = true;
              lspSignature.enable = true;
              servers.basedpyright.settings.basedpyright.analysis = {
                extraPaths = pythonExtraPaths;
                typeCheckingMode = "standard";
                # Every symbol under extraPaths is otherwise offered as an
                # auto-import candidate, which buries the real completions.
                autoImportCompletions = false;
              };
              mappings.format = null;
            };

            formatter.conform-nvim.setupOpts.formatters.ruff.args = lib.mkForce [
              "format"
              "--force-exclude"
              "--stdin-filename"
              "$FILENAME"
              "-"
            ];

            formatter.conform-nvim.setupOpts = {
              formatters.treefmt = {
                command = lib.getExe pkgs.nixfmt-tree;
                # treefmt resolves its tree root from the binary's own store
                # path unless told otherwise, which puts $FILENAME outside the
                # tree and aborts; cwd below is the file's directory.
                args = [
                  "--tree-root"
                  "."
                  "--stdin"
                  "$FILENAME"
                ];
                stdin = true;
                cwd = lib.generators.mkLuaInline "function(self, ctx) return ctx.dirname end";
              };
              formatters_by_ft.nix = [ "treefmt" ];
              # Blank line before every \begin and after every \end. Mode 4
              # also applies when \begin already sits on its own line (3 does
              # not). Math-inner envs are exempt: a blank line in math mode is
              # a compile error. document is exempt too: the preamble is never
              # reformatted, so blank lines added before \begin{document} are
              # never condensed and pile up on every run. minipage is exempt:
              # side-by-side minipages share one paragraph, and a blank line
              # between them stacks them. preserveBlankLines = 0 stops mode 4
              # from adding a blank line beside an existing one on each run.
              # -c keeps indent.log out of the project.
              formatters.latexindent.args = [
                "-m"
                "-l=${
                  (pkgs.formats.yaml { }).generate "latexindent.yaml" {
                    modifyLineBreaks.preserveBlankLines = 0;
                    modifyLineBreaks.environments = {
                      BeginStartsOnOwnLine = 4;
                      EndFinishesWithLineBreak = 4;
                    }
                    //
                      lib.genAttrs
                        [
                          "aligned"
                          "alignedat"
                          "gathered"
                          "split"
                          "cases"
                          "array"
                          "matrix"
                          "pmatrix"
                          "bmatrix"
                          "document"
                          "minipage"
                        ]
                        (_: {
                          BeginStartsOnOwnLine = 0;
                          EndFinishesWithLineBreak = 0;
                        });
                  }
                }"
                "-c=/tmp/"
                "-"
              ];
            };

            # nixd fetches its config via workspace/configuration section
            # "nixd", so it has to sit under that key or the server silently
            # falls back to its built-in <nixpkgs> NixOS options.
            lsp.servers.nixd.settings.nixd = {
              nixpkgs.expr = "import ${flakeRef}.inputs.nixpkgs { }";
              formatting.command = [ "nixfmt" ];
              options = {
                nixos.expr = "${flakeRef}.${systemAttr}.${hostname}.options";
                home-manager.expr = "${flakeRef}.${systemAttr}.${hostname}.options.home-manager.users.type.getSubOptions []";
              };
            };

            # --- 6. Specific Language Support ---
            languages = {
              enableFormat = true;
              enableTreesitter = true;
              # enableExtraDiagnostics = true;

              nix = {
                enable = true;
                # Formatting comes from the treefmt entry above, not an nvf preset.
                format.enable = false;
                lsp.enable = true;
                lsp.servers = [ "nixd" ];
              };

              bash.enable = true;
              python = {
                enable = true;
                format = {
                  enable = true;
                  type = [
                    "ruff-fix"
                    "ruff"
                  ];
                };
                lsp = {
                  enable = true;
                  servers = [ "basedpyright" ];
                };
              };
              clang.enable = true;
              tex = {
                enable = true;
                # vimtex does its own syntax highlighting (math, conceal,
                # environment-aware motions); a latex treesitter parser makes
                # nvf's start-for-every-filetype autocmd take over and vimtex
                # warns "Syntax highlighting is controlled by Tree-sitter".
                treesitter.enable = false;
                # tex-fmt can't insert blank lines around environments.
                format.type = [ "latexindent" ];
              };
              typst = {
                enable = true;
                extensions.typst-preview-nvim.enable = true;
                format.enable = true;
                lsp.enable = true;
                treesitter.enable = true;
              };
            };

            keymaps = nvimKeymaps;

            #End of Vim
          };
          ############
        };
      };
    };
}
