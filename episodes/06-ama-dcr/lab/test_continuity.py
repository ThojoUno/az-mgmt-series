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
        commands = re.findall(r'```bash\n(.*?)```', guide, flags=re.S)
        association_commands = [c for c in commands if 'association create' in c]
        self.assertEqual(len(association_commands), 1)
        self.assertIn('--resource "$LINUX_VM_ID"', association_commands[0])
        self.assertRegex(guide, r'LINUX_VM_ID=.*-n vm-ep06-linux\b')
        self.assertNotIn('ASSOCIATE_RULE=', guide)


if __name__ == '__main__':
    unittest.main()
