"""Unit tests for check_gdscript_conventions.py."""

import unittest

from check_gdscript_conventions import check_text


class CheckGdscriptConventionsTest(unittest.TestCase):
    def test_valid_rpc_three_and_four_options_pass(self) -> None:
        source = """\
@rpc("any_peer", "call_remote", "reliable")
func request_join(code: String) -> void:
\tpass

@rpc('authority', 'call_local', 'unreliable_ordered', 1)
func sync_positions(positions: Dictionary) -> void:
\tpass
"""
        self.assertEqual(check_text("sample.gd", source), [])

    def test_multiline_rpc_with_trailing_comma_and_comment_passes(self) -> None:
        source = """\
@rpc(
\t"any_peer",
\t"call_local",
\t"reliable",
)
# Host validates sender id.
func request_check() -> void:
\tpass
"""
        self.assertEqual(check_text("sample.gd", source), [])

    def test_rpc_missing_transfer_mode_or_wrong_order_fails(self) -> None:
        source = """\
@rpc("any_peer", "call_remote")
func request_join() -> void:
\tpass

@rpc("reliable", "any_peer", "call_remote")
func request_other() -> void:
\tpass

@rpc
func bare_rpc() -> void:
\tpass

@rpc("any_peer", "call_remote", "fast")
func unknown_option() -> void:
\tpass

@rpc("any_peer", "call_remote", "reliable", "bad")
func invalid_channel() -> void:
\tpass
"""
        errors = check_text("sample.gd", source)
        self.assertEqual(len(errors), 5)
        for error in errors:
            self.assertIn("rpc-options", error)

    def test_rpc_private_function_name_fails(self) -> None:
        source = """\
@rpc("authority", "call_remote", "reliable")
@warning_ignore("unused_parameter")
func _sync_secret(value: int) -> void:
\tpass
"""
        errors = check_text("sample.gd", source)
        self.assertEqual(len(errors), 1)
        self.assertIn("rpc-private-name", errors[0])

    def test_rpc_private_function_name_fails_after_multiline_annotation(self) -> None:
        source = """\
@rpc("authority", "call_remote", "reliable")
@warning_ignore(
\t"unused_parameter",
)
func _sync_secret(value: int) -> void:
\tpass
"""
        errors = check_text("sample.gd", source)
        self.assertEqual(len(errors), 1)
        self.assertIn("rpc-private-name", errors[0])

    def test_extends_refcounted_all_forms_fail_and_valid_code_passes(self) -> None:
        source = """\
class_name Rules
extends RefCounted
# extends RefCounted
class_name InlineRules extends RefCounted
class Inner extends RefCounted:
\tpass
class IndentedInner:
\textends RefCounted
"""
        errors = check_text("sample.gd", source)
        self.assertEqual(len(errors), 4)
        for error in errors:
            self.assertIn("no-extends-refcounted", error)
        self.assertEqual(
            check_text(
                "node.gd",
                'class_name Foo extends Node\nvar text := "extends RefCounted"\n',
            ),
            [],
        )

    def test_push_error_not_implemented_single_and_multiline_fail(self) -> None:
        source = """\
func do_work() -> void:
\tpush_error("Not Implemented yet")
\tpush_error(
\t\t"not implemented"
\t)
\tpush_error(
\t\t# not implemented
\t\t"Invalid player id"
\t)
\t# push_error("not implemented")
\tpush_error("a" if not implemented else "b")
\tpush_error("Invalid player id")
"""
        errors = check_text("sample.gd", source)
        self.assertEqual(len(errors), 2)
        for error in errors:
            self.assertIn("no-push-error-not-implemented", error)


if __name__ == "__main__":
    unittest.main()
