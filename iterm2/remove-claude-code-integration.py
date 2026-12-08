#!/usr/bin/env python3
"""Strip iTerm2's Claude Code integration from its preferences.

Removes the builtin.claudeCode workgroup triggers from every profile and
clears ClaudeCodeTriggersInstalled. Deliberately leaves two flags set:
NoSyncSuppressClaudeCodeIntegrationRepairPrompt stops iTerm2 offering to
"repair" the integration, NoSyncClaudeCodeIntegrationCompleted stops it
offering to install one, and a repair or install is what rewrites
~/.claude/settings.json over a symlink into a separately managed repo.

The integration was removed from this machine on 2026-12-07, so this script
exists for the case where it comes back — an iTerm2 update, or the menu item
chosen by hand.

iTerm2 must be quit: it holds preferences in memory and flushes them on exit,
so a write underneath a running iTerm2 is lost. configure.py sidesteps that by
going through the iTerm2 API, which has no equivalent for removing triggers,
hence `defaults export` / `defaults import` here -- that at least goes through
cfprefsd rather than writing the plist file behind its back.

Unlike configure.py, this defaults to a dry run and needs --apply to write.
A profile's triggers are not recoverable from the UI once gone, so the safe
default is inverted on purpose.

Usage:  ./remove-claude-code-integration.py [--apply]
"""
import plistlib, subprocess, sys, time, os

DOMAIN = "com.googlecode.iterm2"
APPLY = "--apply" in sys.argv

if subprocess.run(["pgrep", "-x", "iTerm2"], capture_output=True).returncode == 0:
    sys.exit("iTerm2 is running. Quit it first (Cmd-Q) -- it would overwrite this change on exit.")

tmp = f"/tmp/iterm2-prefs-{os.getpid()}.plist"
subprocess.run(["defaults", "export", DOMAIN, tmp], check=True)
with open(tmp, "rb") as f:
    prefs = plistlib.load(f)

def is_claude_trigger(t):
    return (t.get("parameter") == "builtin.claudeCode"
            or (t.get("action", "").endswith("WorkgroupTrigger")
                and t.get("eventParams", {}).get("jobName") == "claude"))

removed = 0
for profile in prefs.get("New Bookmarks", []):
    triggers = profile.get("Triggers")
    if not triggers:
        continue
    kept = [t for t in triggers if not is_claude_trigger(t)]
    if len(kept) != len(triggers):
        removed += len(triggers) - len(kept)
        print(f"  {profile.get('Name', '?')}: dropping {len(triggers) - len(kept)} trigger(s)")
        if kept:
            profile["Triggers"] = kept
        else:
            del profile["Triggers"]

flag = prefs.get("ClaudeCodeTriggersInstalled")
if flag:
    print(f"  ClaudeCodeTriggersInstalled: {flag} -> 0")
    prefs["ClaudeCodeTriggersInstalled"] = 0

print(f"\n{removed} trigger(s) matched.")
print("Kept: NoSyncSuppressClaudeCodeIntegrationRepairPrompt =",
      prefs.get("NoSyncSuppressClaudeCodeIntegrationRepairPrompt"))

if not APPLY:
    print("\nDry run. Re-run with --apply to write.")
    os.unlink(tmp)
    sys.exit(0)

backup = os.path.expanduser(f"~/Library/Preferences/{DOMAIN}.plist.bak-{time.strftime('%Y%m%d%H%M%S')}")
subprocess.run(["defaults", "export", DOMAIN, backup], check=True)
with open(tmp, "wb") as f:
    plistlib.dump(prefs, f)
subprocess.run(["defaults", "import", DOMAIN, tmp], check=True)
os.unlink(tmp)
print(f"\nApplied. Backup: {backup}")
print(f"Restore with:  defaults import {DOMAIN} {backup}")
