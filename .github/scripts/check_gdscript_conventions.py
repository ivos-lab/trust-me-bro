#!/usr/bin/env python3
"""Check mechanical GDScript conventions that gdtoolkit cannot enforce."""

from pathlib import Path
import re
import sys

RPC_MODES = {"any_peer", "authority"}
RPC_SYNC = {"call_remote", "call_local"}
RPC_TRANSFER = {"reliable", "unreliable", "unreliable_ordered"}

RPC_START_RE = re.compile(r"^@rpc(?=\s|\(|$)")
FUNC_NAME_RE = re.compile(r"^(?:static\s+)?func\s+([A-Za-z_][A-Za-z0-9_]*)\b")
EXTENDS_REFCOUNTED_RE = re.compile(r"^extends\s+RefCounted(?:\s*(?:#.*)?)$")
PUSH_ERROR_NOT_IMPL_RE = re.compile(
    r'\bpush_error\s*\([^)]*["\'][^"\']*not implemented[^"\']*["\']',
    re.IGNORECASE,
)
STRING_LITERAL_RE = re.compile(r'^["\']([a-z_]+)["\']$')


def _strip_comment(line: str) -> str:
    """Return line text before any '#' outside quotes."""
    in_quote = ""
    escaped = False
    for index, char in enumerate(line):
        if escaped:
            escaped = False
            continue
        if char == "\\" and in_quote:
            escaped = True
            continue
        if char in ('"', "'"):
            if not in_quote:
                in_quote = char
            elif in_quote == char:
                in_quote = ""
        elif char == "#" and not in_quote:
            return line[:index]
    return line


def _validate_rpc_args(raw_args: str) -> bool:
    parts = [part.strip() for part in raw_args.split(",") if part.strip()]
    if len(parts) not in (3, 4):
        return False
    parsed = [STRING_LITERAL_RE.match(part) for part in parts[:3]]
    if not all(parsed):
        return False
    mode, sync, transfer = (match.group(1) for match in parsed)
    if mode not in RPC_MODES or sync not in RPC_SYNC or transfer not in RPC_TRANSFER:
        return False
    if len(parts) == 4 and not re.fullmatch(r"\d+", parts[3]):
        return False
    return True


def _find_rpc_func(lines: list[str], start_index: int, inline_tail: str) -> tuple[int, str] | None:
    tail_match = FUNC_NAME_RE.match(inline_tail.strip())
    if tail_match:
        return start_index + 1, tail_match.group(1)

    for index in range(start_index + 1, len(lines)):
        stripped = _strip_comment(lines[index]).strip()
        if not stripped or stripped.startswith("@"):
            continue
        func_match = FUNC_NAME_RE.match(stripped)
        if func_match:
            return index + 1, func_match.group(1)
        return None
    return None


def check_text(path: str, text: str) -> list[str]:
    errors: list[str] = []
    lines = text.splitlines()
    index = 0

    while index < len(lines):
        line_no = index + 1
        raw_line = lines[index]
        stripped = raw_line.strip()

        if stripped.startswith("#"):
            index += 1
            continue

        code_only = _strip_comment(raw_line)
        code_stripped = code_only.strip()

        if EXTENDS_REFCOUNTED_RE.match(raw_line):
            errors.append(
                f"{path}:{line_no}: Error: Omit redundant 'extends RefCounted' "
                "(no-extends-refcounted)"
            )

        if PUSH_ERROR_NOT_IMPL_RE.search(code_only):
            errors.append(
                f"{path}:{line_no}: Error: Use @abstract instead of "
                'push_error("not implemented") (no-push-error-not-implemented)'
            )

        if RPC_START_RE.match(code_stripped):
            after_rpc = code_stripped[4:].lstrip()
            end_index = index
            inline_tail = ""

            if not after_rpc.startswith("("):
                errors.append(
                    f"{path}:{line_no}: Error: @rpc must list 3 options in order: "
                    "mode, sync, transfer (rpc-options)"
                )
                inline_tail = after_rpc
            else:
                collected = after_rpc[1:]
                while ")" not in collected and end_index + 1 < len(lines):
                    end_index += 1
                    collected += " " + _strip_comment(lines[end_index]).strip()

                if ")" not in collected:
                    errors.append(
                        f"{path}:{line_no}: Error: Unclosed @rpc annotation (rpc-options)"
                    )
                else:
                    args_text, inline_tail = collected.split(")", 1)
                    if not _validate_rpc_args(args_text):
                        errors.append(
                            f"{path}:{line_no}: Error: @rpc must list 3 options in order: "
                            "mode, sync, transfer (rpc-options)"
                        )

            rpc_func = _find_rpc_func(lines, end_index, inline_tail)
            if rpc_func and rpc_func[1].startswith("_"):
                func_line, func_name = rpc_func
                errors.append(
                    f"{path}:{func_line}: Error: @rpc function '{func_name}' must not "
                    "start with '_' (rpc-private-name)"
                )

            index = end_index + 1
            continue

        index += 1

    return errors


def main(argv: list[str]) -> int:
    if not argv:
        return 0

    all_errors: list[str] = []
    for raw_path in argv:
        file_path = Path(raw_path)
        if not file_path.is_file():
            all_errors.append(f"{raw_path}:1: Error: File not found")
            continue
        all_errors.extend(check_text(raw_path, file_path.read_text(encoding="utf-8")))

    for error in all_errors:
        print(error)

    return 1 if all_errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
