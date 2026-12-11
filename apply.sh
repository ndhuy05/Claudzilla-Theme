#!/usr/bin/env bash
# Apply these claudzilla customizations to this machine. Run it from wherever this folder lives.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
DEST="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
CZ="${CLAUDZILLA_DIR:-$HOME/claudzilla}"
MARGIN=plugins/margin/hooks/register.tsx

# Check before changing anything, so a missing piece never leaves a half-applied setup.
[ -d "$CZ/.git" ] || { echo "apply.sh: no claudzilla clone at $CZ; install claudzilla first" >&2; exit 1; }
[ -d "$DEST/hud" ] && [ -d "$DEST/themes" ] ||
  { echo "apply.sh: claudzilla's hud part is missing; run $CZ/install.sh --add hud first" >&2; exit 1; }

# Older versions of this script recolored the panel by editing the clone, which stops claudzilla's auto-update.
# Undo that edit; the colors now come from the palette key in claudzilla.json.
# It refuses when the file holds edits other than the two recolored lines, so nothing else is lost.
if ! git -C "$CZ" diff --quiet -- "$MARGIN"; then
  if git -C "$CZ" diff -U0 -- "$MARGIN" | grep -vE '^(\+\+\+|---) ' | grep -E '^[+-]' |
     grep -vE '^[+-]const (HUD|DIM) = ' >/dev/null; then
    echo "apply.sh: $CZ/$MARGIN has edits besides the panel recolor; resolve them first" >&2
    exit 1
  fi
  git -C "$CZ" checkout -- "$MARGIN"
fi
# The prompt card patch at the end edits the clone, so undo it before updating; refuse if the file holds other edits.
FOLIO=plugins/folio/hooks/register.tsx
CARD='// claudzilla-theme: no prompt card'
if ! git -C "$CZ" diff --quiet -- "$FOLIO"; then
  if git -C "$CZ" diff -U0 -- "$FOLIO" | grep -vE '^(\+\+\+|---) ' | grep -E '^[+-]' |
     grep -vF "$CARD" >/dev/null; then
    echo "apply.sh: $CZ/$FOLIO has edits besides the prompt card patch; resolve them first" >&2
    exit 1
  fi
  git -C "$CZ" checkout -- "$FOLIO"
fi
# Same for the rail icon patch at the end.
KIT=plugins/margin/hooks/kit.tsx
if ! git -C "$CZ" diff --quiet -- "$KIT"; then
  if git -C "$CZ" diff -U0 -- "$KIT" | grep -vE '^(\+\+\+|---) ' | grep -E '^[+-]' |
     grep -vE '^[+-]export const ICON = ' >/dev/null; then
    echo "apply.sh: $CZ/$KIT has edits besides the rail icon patch; resolve them first" >&2
    exit 1
  fi
  git -C "$CZ" checkout -- "$KIT"
fi
# The History patch at the end hides slash commands. Undo it only when the file is exactly that patch of its committed copy.
HIST=plugins/margin/hooks/tab-history.tsx
HIDE=$(cat <<'PERL'
$n += s{^(export async function draw\()}{// claudzilla-theme: History hides slash commands; a hidden row passes its Rewound or Compacted line to the next row kept.
const hideCommands = ({ prompts, rows }: Pick<HistoryReads, 'prompts' | 'rows'>, isCommand: (prompt: Prompt) => boolean) => {
  const kept: Pick<HistoryReads, 'prompts' | 'rows'> = { prompts: [], rows: [] }
  let marker: HistoryReads['rows'][number]['marker']
  prompts.forEach((prompt, i) => {
    const own = rows[i]?.marker
    // Compacted outranks Rewound: the rows under it draw faint.
    if (own && marker !== 'Compacted') marker = own
    if (isCommand(prompt)) return
    kept.prompts.push(prompt)
    kept.rows.push({ isLive: rows[i]?.isLive ?? false, marker })
    marker = undefined
  })
  return kept
}

$1}m;
$n += s{const \{ all, prompts, drawnOnly, commands, rows \} = await ctx\.reads\(\)}{const { all: every, drawnOnly, commands, ...got } = await ctx.reads()
  const all = every.filter(prompt => !isCommand(prompt))
  const { prompts, rows } = hideCommands(got, isCommand)};
# Dies inside the program, not in END, so perl -i leaves the file untouched when either line is missing.
die "apply.sh: expected 2 History lines in margin tab-history.tsx, changed $n\n" if $n != 2;
PERL
)
if ! git -C "$CZ" diff --quiet -- "$HIST"; then
  git -C "$CZ" show "HEAD:$HIST" | perl -0777 -pe "$HIDE" | cmp -s - "$CZ/$HIST" ||
    { echo "apply.sh: $CZ/$HIST has edits besides the History patch; resolve them first" >&2; exit 1; }
  git -C "$CZ" checkout -- "$HIST"
fi
# Like claudzilla's own updater, move only to the newest release tag, never past it.
{ git -C "$CZ" fetch -q &&
  git -C "$CZ" merge -q --ff-only "$(git -C "$CZ" describe --tags --abbrev=0 --match 'v[0-9]*' '@{u}')"; } ||
  echo "apply.sh: claudzilla update failed; continuing with the current version" >&2

link() {  # $1 source, $2 destination; a real file or folder already there is kept as a backup
  if [ -e "$2" ] && [ ! -L "$2" ]; then
    local bak
    bak="$2.bak.$(date +%Y%m%d-%H%M%S)"
    mv "$2" "$bak"
    echo "apply.sh: moved your existing $2 to $bak" >&2
  fi
  ln -sfn "$1" "$2"
}

# The status line runs hud-filter.pl through this link, so the folder can live at any path.
link "$HERE" "$DEST/claudzilla-theme"

# The installer reads this file and never writes it, so a link keeps edits here live.
link "$HERE/settings.overrides.json" "$DEST/settings.overrides.json"

# The installer rewrites claudzilla.json (its "install" key), so merge our keys in instead of linking.
node -e '
const fs=require("fs"),[mine,dst]=process.argv.slice(1);
const cur=fs.existsSync(dst)?JSON.parse(fs.readFileSync(dst,"utf8")):{};
const add=JSON.parse(fs.readFileSync(mine,"utf8"));
fs.writeFileSync(dst,JSON.stringify({...cur,...add,hud:{...cur.hud,...add.hud}},null,2)+"\n")' \
  "$HERE/claudzilla.json" "$DEST/claudzilla.json"

# Merges settings.overrides.json into settings.json.
"$CZ/install.sh" "$@"

# After the installer, which can rebuild themes/ and drop a link added before it.
link "$HERE/theme.json" "$DEST/themes/opencode.json"

# folio draws each typed prompt as a card and has no setting to stop it; return early so Claude Code's own message shows.
# The return sits after folio's transcript and image bookkeeping, which its rail needs, and skips only the card.
# claudzilla's auto-update waits while a release touches folio, so update by running this script again.
# Each patch reads the whole file and dies before perl -i writes it, so a mismatch leaves the file untouched.
CARD="$CARD" perl -0777 -i -pe '
  $n = s{^(\s*)(const tag = sent && time \?)}{$1return native $ENV{CARD}\n$1$2}gm || 0;
  die "apply.sh: expected 1 prompt card line in folio register.tsx, changed $n\n" if $n != 1' "$CZ/$FOLIO"

# Rail icons: Material Design, solid shapes that read better at one cell than the default Codicons.
# Each value is swapped in place, so a tab a later release adds keeps its own icon.
perl -0777 -i -pe '
  my %md = (Overview => "F0208", History => "F02DA", Explorer => "F024B", Git => "F02A2", Guide => "F05DA", Worlds => "F01E7");
  $n = 0;
  s{^(export const ICON = \{.*)$}{my $l = $1; for my $k (keys %md) { $n += $l =~ s/\b$k: [\x27"][^\x27"]*[\x27"]/$k: "\\u{$md{$k}}"/ } $l}me;
  die "apply.sh: expected 6 rail icons in margin kit.tsx, changed $n\n" if $n != 6' "$CZ/$KIT"

# History: slash commands such as /effort or /plugins fill half the list, so it shows only typed prompts.
perl -0777 -i -pe "$HIDE" "$CZ/$HIST"
