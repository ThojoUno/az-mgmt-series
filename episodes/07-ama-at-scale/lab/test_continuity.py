"""Verify the compiled Episode 7 policy deployment without contacting Azure."""
import json
import os
import re
import shutil
import subprocess
import unittest
from pathlib import Path

LAB = Path(__file__).resolve().parent
BICEP = shutil.which('bicep') or Path.home() / '.azure/bin/bicep'
POLICIES = {
    'ep07-windows-events': 'eab1f514-22e3-42e3-9a1f-e1dc9199355c',
    'ep07-linux-syslog': '2ea82cdd-f2e8-4500-af75-67a2e084ca74',
}
IMAGE_ALLOWLISTS = {
    'ep07-windows-events': 'listOfWindowsImageIdToInclude',
    'ep07-linux-syslog': 'listOfLinuxImageIdToInclude',
}


def resources(template):
    result = template['resources']
    declarations = result.values() if isinstance(result, dict) else result
    return [resource for resource in declarations if not resource.get('existing', False)]


class Episode7(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.template = json.loads(subprocess.check_output([
            BICEP, 'build', '--no-restore', '--stdout', LAB / 'policy.bicep',
        ], text=True))
        cls.access = json.loads(subprocess.check_output([
            BICEP, 'build', '--no-restore', '--stdout', LAB / 'access.bicep',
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
            self.assertFalse(params['enableTelemetry']['value'])
            self.assertNotIn('roleDefinitionIds', params)  # No grants from the AVM itself.
            self.assertNotIn('additionalResourceGroupResourceIDsToAssignRbacTo', params)
            self.assertNotIn('scope', assignment)
            self.assertNotIn('resourceGroup', assignment)
            self.assertNotIn('subscriptionId', assignment)

    def test_approved_image_allowlists_extend_each_supported_image_guardrail(self):
        deployments = {r['name']: r for r in resources(self.template)}
        for policy_name, allowlist in IMAGE_ALLOWLISTS.items():
            with self.subTest(policy=policy_name):
                params = deployments[policy_name]['properties']['parameters']['parameters']['value']
                self.assertEqual(params.get('scopeToSupportedImages'), {'value': True})
                self.assertEqual(params.get(allowlist), {'value': f"[parameters('{allowlist}')]"})
                self.assertEqual(set(params), {'dcrResourceId', 'scopeToSupportedImages', allowlist})
                template_param = self.template['parameters'][allowlist]
                self.assertEqual(template_param['type'], 'array')
                self.assertEqual(template_param['items'], {'type': 'string'})
                self.assertEqual(template_param['defaultValue'], [])

    def test_sample_parameters_keep_image_exceptions_empty_and_enforcement_off(self):
        env = os.environ.copy()
        env.pop('EP07_ENFORCEMENT_MODE', None)
        compiled = json.loads(subprocess.check_output([
            BICEP, 'build-params', '--no-restore', '--stdout', LAB / 'policy.bicepparam',
        ], text=True, env=env))
        params = json.loads(compiled['parametersJson'])['parameters']
        self.assertEqual(self.template['parameters']['enforcementMode']['defaultValue'], 'DoNotEnforce')
        self.assertEqual(params['enforcementMode'], {'value': 'DoNotEnforce'})
        for allowlist in IMAGE_ALLOWLISTS.values():
            self.assertEqual(params.get(allowlist), {'value': []})
        for deployment in resources(self.template):
            if deployment['name'] in POLICIES:
                self.assertEqual(deployment['properties']['parameters']['enforcementMode'],
                                 {'value': "[parameters('enforcementMode')]"})

    def test_first_preview_does_not_depend_on_new_policy_principals(self):
        self.assertEqual({r['name'] for r in resources(self.template)}, set(POLICIES))

    def test_lab_does_not_ship_any_workload_or_baseline_deployments(self):
        self.assertEqual({p.name for p in LAB.rglob('*.bicep')}, {
            'policy.bicep', 'access.bicep', 'dcr-read.bicep', 'workload-access.bicep',
        })
        self.assertEqual({p.name for p in LAB.rglob('*.bicepparam')}, {'policy.bicepparam'})
        self.assertEqual({(r['type'], r['name']) for r in resources(self.access)}, {
            ('Microsoft.Resources/deployments', name)
            for name in {'ep07-workload-access', 'ep07-dcr-read'}
        })

    def test_grants_are_limited_to_workload_rg_and_exact_rule(self):
        deployments = {r['name']: r for r in resources(self.access)}
        grants = {
            'ep07-workload-access': (None, None, '749f88d5-cbae-40b8-bcfc-e573ddc772fa'),
            'ep07-dcr-read': ('rg-ep06-events-rule', 'dcr-ep06-events',
                              'acdd72a7-3385-48ef-bd42-f606fba81ae7'),
        }
        for name, (resource_group, dcr_name, role_id) in grants.items():
            with self.subTest(deployment=name):
                self.assertIn(name, deployments.keys())
                deployment = deployments[name]
                self.assertEqual(deployment.get('resourceGroup'), resource_group)
                self.assertNotIn('scope', deployment)
                self.assertNotIn('subscriptionId', deployment)
                properties = deployment['properties']
                self.assertEqual(properties['expressionEvaluationOptions'], {'scope': 'inner'})
                template = properties['template']
                self.assertTrue(template['$schema'].endswith('/deploymentTemplate.json#'))
                assignments = resources(template)
                self.assertEqual(len(assignments), 1)  # One ARM loop, one grant per identity.
                grant = assignments[0]
                self.assertEqual(grant['type'], 'Microsoft.Authorization/roleAssignments')
                scope = grant.get('scope')
                if dcr_name:
                    self.assertEqual(scope, f"[resourceId('Microsoft.Insights/dataCollectionRules', '{dcr_name}')]")
                else:
                    self.assertIsNone(scope)
                role = grant['properties']['roleDefinitionId']
                role_var = re.fullmatch(r"\[variables\('([^']+)'\)\]", role)
                if role_var:
                    role = template['variables'][role_var[1]]
                self.assertEqual(role, f"[subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '{role_id}')]")
                self.assertEqual(grant['properties']['principalType'], 'ServicePrincipal')

    def test_role_grant_names_use_the_actual_scope_role_definition_and_principal(self):
        top = resources(self.access)
        templates = [self.access] + [r['properties']['template'] for r in top
                                       if r['type'] == 'Microsoft.Resources/deployments']
        grants = [r for t in templates for r in resources(t)
                  if r['type'] == 'Microsoft.Authorization/roleAssignments']
        self.assertEqual(len(grants), 2)
        for grant in grants:
            with self.subTest(grant=grant['copy']['name']):
                scope = grant.get('scope', '[resourceGroup().id]')[1:-1]
                role = grant['properties']['roleDefinitionId'][1:-1]
                principal = grant['properties']['principalId'][1:-1]
                self.assertEqual(grant['name'], f'[guid({scope}, {role}, {principal})]')

    def test_grant_preview_requires_two_concrete_principal_ids(self):
        expected = ['windowsPrincipalId', 'linuxPrincipalId']
        self.assertEqual(set(self.access['parameters']), set(expected))
        for name in expected:
            param = self.access['parameters'][name]
            self.assertEqual(param['type'], 'string')
            self.assertNotIn('defaultValue', param)
        principal_list = self.access['variables']['policyPrincipalIds']
        self.assertEqual(principal_list, [f"[parameters('{name}')]" for name in expected])
        for deployment in resources(self.access):
            with self.subTest(deployment=deployment['name']):
                props = deployment['properties']
                self.assertEqual(props['parameters']['principalIds']['value'], "[variables('policyPrincipalIds')]")
                self.assertNotIn('dependsOn', deployment)
                grant = resources(props['template'])[0]
                self.assertEqual(grant['copy']['count'], "[length(parameters('principalIds'))]")
                self.assertEqual(grant['properties']['principalId'], "[parameters('principalIds')[copyIndex()]]")


if __name__ == '__main__':
    unittest.main()
