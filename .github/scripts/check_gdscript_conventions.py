#!/usr/bin/env python3
"""Check mechanical GDScript conventions that gdtoolkit cannot enforce."""

from pathlib import Path
import re
import sys

RPC_MODES = {"any_peer", "authority"}
RPC_SYNC = {"call_remote", "call_local"}
RPC_TRANSFER = {"reliable", "unreliable", "unreliable_ordered"}
RPC_OPTIONS_ERROR = (
    "@rpc must list 3 options in order: mode, sync, transfer (rpc-options)"
)

RPC_START_RE = re.compile(r"^@rpc(?=\s|\(|$)")
ANNOTATION_CALL_RE = re.compile(r"^@[A-Za-z_][A-Za-z0-9_]*\s*\(")
ANNOTATION_BARE_RE = re.compile(r"^@[A-Za-z_][A-Za-z0-9_]*\s*")
FUNC_NAME_RE = re.compile(r"^(?:static\s+)?func\s+([A-Za-z_][A-Za-z0-9_]*)\b")
EXTENDS_REFCOUNTED_RE = re.compile(
    r"^(?:(?:@abstract\s+)?(?:class_name|class)\s+[A-Za-z_][A-Za-z0-9_]*\s+)?"
    r"extends\s+RefCounted(?:\s*:)?$"
)
PUSH_ERROR_START_RE = re.compile(r"\bpush_error\s*\(")
STRING_TOKEN_RE = re.compile(r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'')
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


def _read_paren_group(
    lines: list[str], start_index: int, after_open: str
) -> tuple[str, int, str, bool]:
    """Read from after '(' to its matching ')', ignoring quotes and comments."""
    depth = 1
    chunks: list[str] = []
    end_index = start_index
    segment = after_open

    while True:
        in_quote = ""
        escaped = False
        for pos, char in enumerate(segment):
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
            elif not in_quote:
                if char == "(":
                    depth += 1
                elif char == ")":
                    depth -= 1
                    if depth == 0:
                        chunks.append(segment[:pos])
                        return " ".join(chunks), end_index, segment[pos + 1 :], True
        chunks.append(segment)
        if end_index + 1 >= len(lines):
            return " ".join(chunks), end_index, "", False
        end_index += 1
        segment = _strip_comment(lines[end_index]).strip()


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

    index = start_index + 1
    while index < len(lines):
        stripped = _strip_comment(lines[index]).strip()
        if not stripped:
            index += 1
            continue
        if stripped.startswith("@"):
            ann_match = ANNOTATION_CALL_RE.match(stripped)
            if ann_match:
                _, index, tail, _ = _read_paren_group(
                    lines, index, stripped[ann_match.end() :]
                )
            else:
                tail = ANNOTATION_BARE_RE.sub("", stripped)
            tail_match = FUNC_NAME_RE.match(tail.strip())
            if tail_match:
                return index + 1, tail_match.group(1)
            index += 1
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

        if EXTENDS_REFCOUNTED_RE.match(code_stripped):
            errors.append(
                f"{path}:{line_no}: Error: Omit redundant 'extends RefCounted' "
                "(no-extends-refcounted)"
            )

        for push_match in PUSH_ERROR_START_RE.finditer(code_only):
            args_text, _, _, _ = _read_paren_group(
                lines, index, code_only[push_match.end() :]
            )
            if any(
                "not implemented" in token.group(0).lower()
                for token in STRING_TOKEN_RE.finditer(args_text)
            ):
                errors.append(
                    f"{path}:{line_no}: Error: Use @abstract instead of "
                    'push_error("not implemented") (no-push-error-not-implemented)'
                )

        if RPC_START_RE.match(code_stripped):
            after_rpc = code_stripped[4:].lstrip()
            end_index = index
            inline_tail = ""

            if not after_rpc.startswith("("):
                errors.append(f"{path}:{line_no}: Error: {RPC_OPTIONS_ERROR}")
                inline_tail = after_rpc
            else:
                args_text, end_index, inline_tail, closed = _read_paren_group(
                    lines, index, after_rpc[1:]
                )
                if not closed:
                    errors.append(
                        f"{path}:{line_no}: Error: Unclosed @rpc annotation (rpc-options)"
                    )
                elif not _validate_rpc_args(args_text):
                    errors.append(f"{path}:{line_no}: Error: {RPC_OPTIONS_ERROR}")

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
