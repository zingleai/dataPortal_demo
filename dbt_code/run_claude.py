#!/usr/bin/env python3
"""
Run Claude Code inside the dbt_code folder via the Claude Agent SDK.

Usage:
    python run_claude.py "your prompt here"

After Claude finishes working, the script automatically commits any changes
and prints the list of files that were modified.
"""

import asyncio
import os
import subprocess
import sys
from pathlib import Path

from dotenv import load_dotenv

# ---------------------------------------------------------------------------
# Load environment variables from .env (AWS credentials, model, etc.)
# ---------------------------------------------------------------------------
SCRIPT_DIR = Path(__file__).resolve().parent
load_dotenv(SCRIPT_DIR / ".env")

from claude_agent_sdk import (
    ClaudeAgentOptions,
    AssistantMessage,
    ResultMessage,
    TextBlock,
    ToolUseBlock,
    ToolResultBlock,
    query,
)


DBT_CODE_DIR = str(SCRIPT_DIR)


def get_git_head_sha(cwd: str) -> str:
    """Return the current HEAD commit SHA in *cwd*."""
    result = subprocess.run(
        ["git", "rev-parse", "HEAD"],
        capture_output=True, text=True, cwd=cwd,
    )
    return result.stdout.strip()


def git_diff_files(cwd: str, before_sha: str) -> list[str]:
    """Return a list of files changed between *before_sha* and HEAD."""
    result = subprocess.run(
        ["git", "diff", "--name-only", before_sha, "HEAD"],
        capture_output=True, text=True, cwd=cwd,
    )
    files = [f for f in result.stdout.strip().splitlines() if f]
    return files


def git_status_files(cwd: str) -> dict[str, list[str]]:
    """Return uncommitted changed / untracked files."""
    result = subprocess.run(
        ["git", "status", "--porcelain"],
        capture_output=True, text=True, cwd=cwd,
    )
    modified = []
    untracked = []
    for line in result.stdout.strip().splitlines():
        if not line:
            continue
        status = line[:2].strip()
        filepath = line[3:]
        if status == "??":
            untracked.append(filepath)
        else:
            modified.append(filepath)
    return {"modified": modified, "untracked": untracked}


def git_commit_all(cwd: str, message: str) -> bool:
    """Stage everything and commit. Returns True if a commit was created."""
    subprocess.run(["git", "add", "-A"], cwd=cwd, check=True)
    result = subprocess.run(
        ["git", "commit", "-m", message],
        capture_output=True, text=True, cwd=cwd,
    )
    return result.returncode == 0


async def run_claude(prompt: str) -> None:
    """Send *prompt* to Claude Code operating inside dbt_code and report changes."""

    before_sha = get_git_head_sha(DBT_CODE_DIR)
    print(f"\n{'='*60}")
    print(f"  Git baseline commit : {before_sha[:12]}")
    print(f"  Working directory   : {DBT_CODE_DIR}")
    print(f"  Prompt              : {prompt}")
    print(f"{'='*60}\n")

    # Pass AWS Bedrock credentials to the Claude CLI subprocess
    env_vars = {}
    for key in (
        "AWS_ACCESS_KEY_ID",
        "AWS_SECRET_ACCESS_KEY",
        "AWS_REGION",
        "ANTHROPIC_MODEL",
        "CLAUDE_CODE_USE_BEDROCK",
    ):
        val = os.environ.get(key)
        if val:
            env_vars[key] = val

    options = ClaudeAgentOptions(
        cwd=DBT_CODE_DIR,
        allowed_tools=["Read", "Write", "Edit", "MultiEdit", "Bash", "Glob", "Grep", "LS"],
        permission_mode="acceptEdits",
        max_turns=50,
        model=os.environ.get("ANTHROPIC_MODEL", "us.anthropic.claude-opus-4-20250514-v1:0"),
        env=env_vars,
    )

    print("--- Claude Code output ---\n")

    async for message in query(prompt=prompt, options=options):
        if isinstance(message, AssistantMessage):
            for block in message.content:
                if isinstance(block, TextBlock):
                    print(block.text)
                elif isinstance(block, ToolUseBlock):
                    print(f"\n[tool_use] {block.name}({', '.join(f'{k}={v!r}' for k, v in (block.input or {}).items())})")
                elif isinstance(block, ToolResultBlock):
                    snippet = (block.content or "")[:300]
                    print(f"[tool_result] {snippet}")
        elif isinstance(message, ResultMessage):
            pass  # final summary – we handle our own below

    print("\n--- End of Claude Code output ---\n")

    # ------------------------------------------------------------------
    # Commit any uncommitted changes so we can diff
    # ------------------------------------------------------------------
    status = git_status_files(DBT_CODE_DIR)
    all_dirty = status["modified"] + status["untracked"]

    if all_dirty:
        print("Committing changes made by Claude Code ...")
        committed = git_commit_all(DBT_CODE_DIR, f"claude-code: {prompt[:72]}")
        if committed:
            print("Commit created.\n")
        else:
            print("Nothing new to commit.\n")

    # ------------------------------------------------------------------
    # Show changed files
    # ------------------------------------------------------------------
    after_sha = get_git_head_sha(DBT_CODE_DIR)

    if before_sha == after_sha:
        print("No files were changed.")
        return

    changed = git_diff_files(DBT_CODE_DIR, before_sha)
    if changed:
        print(f"Files changed (commit {before_sha[:8]}..{after_sha[:8]}):\n")
        for f in changed:
            print(f"  • {f}")
        print(f"\nTotal: {len(changed)} file(s) changed.")
    else:
        print("No files were changed.")


def main():
    if len(sys.argv) < 2:
        print("Usage: python run_claude.py \"<your prompt>\"")
        print("Example: python run_claude.py \"Add a new staging model for inventory data\"")
        sys.exit(1)

    prompt = " ".join(sys.argv[1:])
    asyncio.run(run_claude(prompt))


if __name__ == "__main__":
    main()
