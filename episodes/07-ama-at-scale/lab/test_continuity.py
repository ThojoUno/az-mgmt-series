"""Verify the compiled Episode 7 policy deployment without contacting Azure."""
import json
import subprocess
import unittest
from pathlib import Path

LAB = Path(__file__).resolve().parent
BICEP = Path.home() / '.azure/bin/bicep'
POLICIES = {
    'ep07-windows-events': 'eab1f514-22e3-42e3-9a1f-e1dc9199355c',
    'ep07-linux-syslog': '2ea82cdd-f2e8-4500-af75-67a2e084ca74',
}


def resources(template):
    result = template['resources']
    return list(result.values()) if isinstance(result, dict) else result


class Episode7(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.template = json.loads(subprocess.check_output([
            BICEP, 'build', '--no-restore', '--stdout', LAB / 'policy.bicep',
        ], text=True))

    def test_only_builtin_association_policies_target_the_existing_episode6_rule(self):
        assignments = [r for r in resources(self.template)
                       if r['type'] == 'Microsoft.Resources/deployments'
                       and any(s['type'] == 'Microsoft.Authorization/policyAssignments'
                               for s in resources(r['properties']['template']))]
        self.assertEqual(len(assignments), 2)
        self.assertTrue(self.template['$schema'].endswith('/deploymentTemplate.json#'))
        variables = self.template['variables']
        self.assertEqual(variables['ruleResourceGroup'], 'rg-ep06-events-rule')
        self.assertEqual(variables['vmOnly'][0]['selectors'], [
            {'kind': 'resourceType', 'in': ['Microsoft.Compute/virtualMachines']},
        ])
        for assignment in assignments:
            params = assignment['properties']['parameters']
            self.assertEqual(params['policyDefinitionId']['value'],
                             '/providers/Microsoft.Authorization/policyDefinitions/'
                             + POLICIES[params['name']['value']])
            rule_id = params['parameters']['value']['dcrResourceId']['value']
            self.assertIn("variables('ruleResourceGroup')", rule_id)
            self.assertIn("'Microsoft.Insights/dataCollectionRules', 'dcr-ep06-events'", rule_id)
            self.assertEqual(params['managedIdentities']['value'], {'systemAssigned': True})
            self.assertEqual(params['resourceSelectors']['value'], "[variables('vmOnly')]")
            self.assertNotIn('scope', assignment)
            self.assertNotIn('resourceGroup', assignment)

    def test_lab_does_not_ship_any_workload_or_baseline_deployments(self):
        self.assertEqual({p.name for p in LAB.rglob('*.bicep')}, {'policy.bicep', 'dcr-read.bicep'})
        self.assertEqual({p.name for p in LAB.rglob('*.bicepparam')}, {'policy.bicepparam'})

    def test_grants_are_limited_to_workload_rg_and_exact_rule(self):
        top = resources(self.template)
        access = [r for r in top if r['type'] == 'Microsoft.Authorization/roleAssignments']
        self.assertEqual(len(access), 1)  # One ARM loop, one grant per policy identity.
        self.assertNotIn('scope', access[0])
        self.assertIn('749f88d5-cbae-40b8-bcfc-e573ddc772fa', access[0]['properties']['roleDefinitionId'])
        self.assertEqual(access[0]['properties']['principalType'], 'ServicePrincipal')

        dcr_access = [r for r in top if r.get('resourceGroup') == "[variables('ruleResourceGroup')]"]
        self.assertEqual(len(dcr_access), 1)
        read = resources(dcr_access[0]['properties']['template'])
        self.assertEqual(len(read), 1)
        self.assertEqual(read[0]['type'], 'Microsoft.Authorization/roleAssignments')
        self.assertIn('dcr-ep06-events', read[0]['scope'])
        self.assertIn('acdd72a7-3385-48ef-bd42-f606fba81ae7', read[0]['properties']['roleDefinitionId'])


if __name__ == '__main__':
    unittest.main()
