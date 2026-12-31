"""Run: python3 -m unittest discover -s <this folder>. Uses temporary files only."""
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).with_name("preflight.py")
A, B = "00000000-0000-0000-0000-000000000001", "00000000-0000-0000-0000-000000000002"
GOOD = f'''iac_type: "bicep"
bootstrap_module_name: "alz_azuredevops"
starter_module_version: "v2.6.0"
bootstrap_module_version: "v7.3.4"
subscription_ids:
  management: "{A}"   # comment
  connectivity: "{B}"
move_subscriptions_to_target_management_group: false
service_name: "alz"
environment_name: "demo"
azure_devops_project_name: "contoso-platform"
apply_approvers: ["someone@contoso.com"]
'''


class Preflight(unittest.TestCase):
    def config(self, text, network="none", *flags):
        with tempfile.TemporaryDirectory() as t:
            Path(t, "inputs.yaml").write_text(text)
            Path(t, "platform-landing-zone.yaml").write_text(f'network_type: "{network}"\n')
            return self.run_it("--config", t, *flags)

    def repo(self, placed=(), root_excluded="", placeholder=False):
        with tempfile.TemporaryDirectory() as t:
            base = Path(t, "templates/core/governance/mgmt-groups")
            groups = {"int-root": root_excluded, "landingzones": "'Enable-DDoS-VNET', 'Deploy-VM-Backup'",
                      "platform/platform-management": "", "platform/platform-connectivity": ""}
            for g, ex in groups.items():
                (base / g).mkdir(parents=True, exist_ok=True)
                subs = f"'{A}'" if g.split("-")[-1] in placed else ""
                text = (f"param x = {{\n  managementGroupExcludedPolicyAssignments: [{ex}]\n"
                        f"  subscriptionsToPlaceInManagementGroup: [{subs}]\n}}\n")
                if g == "int-root":
                    text += "// mail: security@yourcompany.com\nparam m = 'security@yourcompany.com'\n"
                if placeholder:
                    text += "param y = '{{location}}'\n"
                (base / g / "main.bicepparam").write_text(text)
            return self.run_it("--repo", t)

    def run_it(self, *args):
        r = subprocess.run([sys.executable, str(SCRIPT), *args], capture_output=True, text=True)
        self.assertEqual(r.stderr, "")
        return r.returncode, r.stdout

    def test_good_config(self):
        self.assertEqual(self.config(GOOD)[0], 0)

    def test_name_clash(self):
        code, out = self.config(GOOD.replace("contoso-platform", "alz-demo"))
        self.assertEqual(code, 1)
        self.assertIn("same name", out)

    def test_name_clash_fixed_with_repo_name(self):
        text = GOOD.replace("contoso-platform", "alz-demo")
        text += 'resource_names:\n  version_control_system_repository: "other"\n'
        self.assertEqual(self.config(text)[0], 0)

    def test_one_subscription(self):
        one = GOOD.replace(B, A)
        code, out = self.config(one)
        self.assertEqual(code, 0)
        self.assertIn("--repo", out)
        self.assertEqual(self.config(one.replace("group: false", "group: true"))[0], 1)

    def test_token_is_flagged_but_not_shown(self):
        token = "a1" * 42
        code, out = self.config(GOOD + f'azure_devops_personal_access_token: "{token}"\n')
        self.assertEqual(code, 1)
        self.assertNotIn(token, out)

    def test_placeholder_and_network(self):
        self.assertEqual(self.config(GOOD.replace(A, "<management-id>"))[0], 1)
        self.assertIn("network_type", self.config(GOOD, "hubNetworking")[1])

    def test_draft_lists_placeholders(self):
        text = GOOD.replace(A, "<id>").replace(B, "<id>").replace("contoso-platform", "<project>")
        text = text.replace("group: false", "group: true")
        code, out = self.config(text, "none", "--draft")
        self.assertEqual(code, 1)  # same placeholder twice, with moves on
        self.assertIn("TODO", out)
        self.assertIn("other than 'alz-demo'", out)
        self.assertEqual(self.config(text.replace("group: true", "group: false"), "none", "--draft")[0], 0)

    def test_repo_placement(self):
        ok = "'Deploy-MDFC-Config-H224', 'Deploy-SvcHealth-BuiltIn'"
        self.assertEqual(self.repo((), ok)[0], 0)
        self.assertEqual(self.repo(("management",), ok)[0], 0)
        code, out = self.repo(("management", "connectivity"), ok)
        self.assertEqual(code, 1)
        self.assertIn("2 groups", out)

    def test_repo_email_and_placeholder(self):
        self.assertIn("Placeholder email", self.repo()[1])
        self.assertIn("unfilled", self.repo(placeholder=True)[1])

    def test_missing_files(self):
        with tempfile.TemporaryDirectory() as t:
            self.assertEqual(self.run_it("--config", t)[0], 2)
            self.assertEqual(self.run_it("--repo", t)[0], 2)


if __name__ == "__main__":
    unittest.main()
