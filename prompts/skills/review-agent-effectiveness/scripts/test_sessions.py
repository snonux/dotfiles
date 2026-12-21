import contextlib
import io
import unittest

import report_sessions
import scan_sessions


class CodexMetadataTest(unittest.TestCase):
    def test_followup_metadata_preserves_worker_identity(self):
        record = scan_sessions.new_rec("codex", "synthetic.jsonl")
        scan_sessions.codex_session_meta(
            record, {"id": "worker", "thread_source": "subagent", "agent_path": "/root/worker"}
        )
        scan_sessions.codex_session_meta(record, {"id": "worker", "thread_source": "user"})

        self.assertTrue(record["sub"])
        self.assertEqual(record["agent"], "/root/worker")

    def test_main_session_stays_a_main_session(self):
        record = scan_sessions.new_rec("codex", "synthetic.jsonl")
        scan_sessions.codex_session_meta(record, {"id": "main", "thread_source": "user"})

        self.assertFalse(record["sub"])


class SessionReportTest(unittest.TestCase):
    def test_reports_tools_with_no_workers(self):
        output = io.StringIO()
        with contextlib.redirect_stdout(output):
            report_sessions.section_subagents([], [])

        self.assertIn("codex  n=0", output.getvalue().splitlines())


if __name__ == "__main__":
    unittest.main()
