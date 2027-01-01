"""Offline contract for the Episode 6 DCR and its deliberate association demo."""
import json
import re
import shutil
import subprocess
import unittest
from pathlib import Path

LAB = Path(__file__).resolve().parent
BICEP = shutil.which('bicep') or Path.home() / '.azure/bin/bicep'


def deployed_types(template):
    resources = template.get('resources', [])
    for resource in (resources.values() if isinstance(resources, dict) else resources):
        if resource.get('existing'):
            continue
        yield resource['type'].lower()
        properties = resource.get('properties')
        if isinstance(properties, dict) and isinstance(properties.get('template'), dict):
            yield from deployed_types(properties['template'])


class Episode6(unittest.TestCase):
    def test_rule_deploy_cannot_create_associations_or_platform_baseline(self):
        built = subprocess.check_output([
            BICEP, 'build', '--no-restore', '--stdout', LAB / 'events-rule.bicep',
        ], text=True)
        template = json.loads(built)
        # The AVM DCR module declares optional locks/roles and two mutually exclusive DCR branches.
        self.assertEqual(set(deployed_types(template)), {
            'microsoft.resources/deployments', 'microsoft.resources/resourcegroups',
            'microsoft.insights/datacollectionrules', 'microsoft.authorization/locks',
        })
        rule_deployment = next(r for r in template['resources'] if r['name'] == 'ep06-events-rule')
        rule_params = rule_deployment['properties']['parameters']
        self.assertNotIn('lock', rule_params)
        self.assertNotIn('roleAssignments', rule_params)
        self.assertEqual(rule_params['name']['value'], 'dcr-ep06-events')
        props = rule_params['dataCollectionRuleProperties']['value']
        self.assertEqual(set(props['dataSources']), {'windowsEventLogs', 'syslog'})
        self.assertEqual(props['destinations']['logAnalytics'][0]['workspaceResourceId'],
                         "[parameters('workspaceResourceId')]")

    def test_lab_guide_creates_only_one_manual_association_on_linux(self):
        guide = (LAB.parent / 'README.md').read_text()
        association_commands = re.findall(
            r'^az monitor data-collection rule association create .+$',
            guide.replace('\\\n', ' '), flags=re.M,
        )
        self.assertEqual(len(association_commands), 1)
        self.assertRegex(association_commands[0], r'--resource "\$\{LINUX_ID:\?[^\"]+\}"')
        self.assertNotIn('ASSOCIATE_RULE=', guide)

    def test_lab_guide_uses_the_selected_workload_for_linux_samples(self):
        guide = (LAB.parent / 'README.md').read_text()
        samples = re.findall(r'^az vm run-command invoke .+$', guide, flags=re.M)
        self.assertEqual(len(samples), 2)
        for command in samples:
            self.assertIn('-g "$RG" -n "$LINUX_VM"', command)
        self.assertIn('../../docs/platform-handoff.md#select-the-existing-workload', guide)
        self.assertNotRegex(guide, r'(?m)^LINUX_(?:VM_)?ID=')

    def test_queries_scope_baseline_and_syslog_to_full_vm_ids(self):
        queries = (LAB.parent / 'queries' / 'demo.kql').read_text()
        windows_id = "'REPLACE_WITH_WINDOWS_VM_RESOURCE_ID'"
        linux_id = "'REPLACE_WITH_LINUX_VM_RESOURCE_ID'"
        self.assertRegex(queries, rf'_ResourceId in~\s*\(\s*{windows_id},\s*{linux_id}\s*\)')
        self.assertRegex(queries, rf'(?m)^Syslog\n[^\n]+\n\| where _ResourceId =~ {linux_id}$')
        self.assertNotRegex(queries, r'_ResourceId\s+endswith')


if __name__ == '__main__':
    unittest.main()
