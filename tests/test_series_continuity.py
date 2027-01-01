"""Offline guardrails for ALZ/AMBA ownership in the series labs."""
import re
import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def episode(number):
    path, = (ROOT / 'episodes').glob(f'{number:02d}-*')
    return path


class SeriesContinuity(unittest.TestCase):
    def test_publication_gate_is_alz_first(self):
        outline = (ROOT / 'docs' / 'series-outline.md').read_text()
        match = re.search(r'\*\*Core release order:\*\* (1 to 13)', outline)
        self.assertIsNotNone(match, 'Publish the dependent labs after the ALZ deployment in episode 4')
        for number in range(1, 6):
            with self.subTest(number=number):
                for name in ('README.md', 'script.md'):
                    self.assertTrue((episode(number) / name).is_file(), f'Episode {number} needs {name}')

    def test_cost_and_troubleshooting_episodes_do_not_provision_a_second_platform(self):
        for number in (0, 8):
            with self.subTest(number=number):
                self.assertFalse(list(episode(number).rglob('*.bicep')), 'Reuse the series platform')
                guide = (episode(number) / 'README.md').read_text()
                self.assertNotRegex(guide, r'az\s+deployment\s+(\w+\s+)*create\b')

    def test_monitoring_policy_lab_does_not_redeploy_baseline(self):
        forbidden = ('operationalinsights/workspaces', 'managedidentity/userassignedidentities',
                     'insights/datacollectionrules', 'AzureMonitorWindowsAgent', 'AzureMonitorLinuxAgent')
        for path in (episode(7) / 'lab').rglob('*.bicep'):
            for name in forbidden:
                with self.subTest(file=path.name, resource=name):
                    # An existing DCR reference is OK; a resource/module deployment is not.
                    for line in path.read_text().splitlines():
                        if name.casefold() in line.casefold() and not re.search(r'\bexisting\b', line):
                            self.assertNotRegex(line, r'^\s*(resource|module)\s')
        self.assertFalse((episode(7) / 'lab/modules/foundation.bicep').exists())

    def test_learner_facing_links_resolve(self):
        markdown = [ROOT / 'README.md', *ROOT.joinpath('docs').glob('*.md'),
                    *ROOT.joinpath('episodes').rglob('*.md')]
        for path in markdown:
            for href in re.findall(r'\]\(([^\s)]+)(?:\s+[^)]*)?\)', path.read_text()):
                target = href.split('#', 1)[0]
                if not target or '://' in target or target.startswith(('mailto:', '/')):
                    continue
                with self.subTest(file=path.relative_to(ROOT), link=target):
                    self.assertTrue((path.parent / target).exists(), f'Missing link: {target}')

    def test_episode_7_handoff_shows_both_resource_ids_labeled(self):
        guide = (episode(7) / 'README.md').read_text()
        self.assertIn('platform-handoff.md#select-the-existing-workload', guide)
        handoff = (ROOT / 'docs' / 'platform-handoff.md').read_text()
        lookup, = (block for block in re.findall(r'```bash\n(.*?)\n```', handoff, re.S) if 'WIN_ID=$(az vm show' in block)
        stub = r'''
set -eu
RG=rg-test-only
WIN_VM=lab-windows
LINUX_VM=lab-linux
az() {
    if [[ "$1 $2" == 'vm list' && "$4" == "$RG" ]]; then return 0; fi
    if [[ "$1 $2" != 'vm show' || "$4" != "$RG" ]]; then return 1; fi
    case "$6" in
        lab-windows) printf 'test-windows-id\n' ;;
        lab-linux) printf 'test-linux-id\n' ;;
        *) return 1 ;;
    esac
}
'''
        result = subprocess.run(['bash'], input=stub + lookup + '\n', text=True,
                                capture_output=True, check=True)
        self.assertEqual(result.stdout.splitlines(), [
            'Windows VM resource ID: test-windows-id',
            'Linux VM resource ID: test-linux-id',
        ])

    def test_episodes_6_through_9_share_the_workload_handoff(self):
        for number in range(6, 10):
            with self.subTest(number=number):
                guide = (episode(number) / 'README.md').read_text()
                self.assertIn('platform-handoff.md#select-the-existing-workload', guide)
                for query in (episode(number) / 'queries').glob('*.kql'):
                    self.assertNotRegex(query.read_text(), r'rg-ep06-ama-dcr|vm-ep06-(win|linux)', msg=str(query))

    def test_assessment_inventory_keeps_result_status_visible(self):
        query = (episode(9) / 'queries/assessment.kql').read_text()
        self.assertRegex(query, r'\|\s*project\b[^|]*\bStatus\s*=\s*tostring\(properties\.status\)')

    def test_estate_report_does_not_assign_a_second_assessment_policy(self):
        text = (episode(22) / 'lab/main.bicep').read_text()
        self.assertNotIn('estate-periodic-check', text)
        self.assertNotIn('authorization/policy-assignment', text)


if __name__ == '__main__':
    unittest.main()
