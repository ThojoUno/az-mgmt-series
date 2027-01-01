"""Offline contract for the OS-specific ARM ID placeholders in the Logs queries."""
import re
import unittest
from pathlib import Path


class QueryTemplateTest(unittest.TestCase):
    def test_queries_bind_the_expected_os_to_its_resource_id_placeholder(self):
        query = (Path(__file__).resolve().parents[1] / 'queries' / 'demo.kql').read_text()
        windows = 'REPLACE_WITH_WINDOWS_VM_RESOURCE_ID'
        linux = 'REPLACE_WITH_LINUX_VM_RESOURCE_ID'
        expected_rows = re.findall(r'^\s*"([^"]+)",\s*"([^"]+)"', query, re.MULTILINE)
        self.assertEqual(dict(expected_rows), {'Windows': windows, 'Linux': linux})
        payload_ids = re.findall(r'^let vmId = "([^"]+)";', query, re.MULTILINE)
        self.assertEqual(payload_ids, [linux, windows])  # Blocks 2 (Syslog) and 3 (Event).
