"""Offline contract tests: execute the real checker with an allowlisted az stub."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest


EPISODE = Path(__file__).resolve().parents[1]
FIXTURE_RG = 'rg-fixture-workload'
FIXTURE_WIN = 'fixture-windows-02'
FIXTURE_LINUX = 'fixture-linux-03'
FIXTURE_SCOPE = f'/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/{FIXTURE_RG}'
FIXTURE_VMS = f'{FIXTURE_SCOPE}/providers/Microsoft.Compute/virtualMachines'
IDENTITIES = FIXTURE_SCOPE + '/providers/Microsoft.ManagedIdentity/userAssignedIdentities'
AMA_ID = f'{IDENTITIES}/id-fixture-ama'
APP_ID = f'{IDENTITIES}/id-fixture-app'
CLIENT_ID = 'aabbccdd-0000-0000-0000-000000000001'
PRINCIPAL_ID = 'eeffabcd-0000-0000-0000-000000000002'

# Only VM lookup and ARM GETs on the fixture routes are allowed.
AZ_STUB = r'''#!/usr/bin/env bash
printf '%s\n' "$*" >> "$AZ_CALL_LOG"
if [[ "${AZURE_CONFIG_DIR:-}" != "$TEST_CONFIG_DIR" ]]; then
  printf 'Unexpected CLI profile\n' >&2; exit 99
fi
case "$*" in
  "vm show --resource-group $TEST_RG --name $TEST_WIN_VM --query id --output tsv")
    printf '%s/%s\n' "$TEST_VM_SCOPE" "$TEST_WIN_VM" ;;
  "vm show --resource-group $TEST_RG --name $TEST_LINUX_VM --query id --output tsv")
    printf '%s/%s\n' "$TEST_VM_SCOPE" "$TEST_LINUX_VM" ;;
  'rest --method get '*)
    case "$*" in
      *'/extensions?'*)
        if [[ -n "$TEST_AMA_EXTENSION" ]]; then
          printf '%s\n' "$TEST_AMA_EXTENSION"
        elif [[ "$TEST_CASE" == unknown-state ]]; then
          printf '%s\n' '{"value":[{"properties":{"publisher":"Microsoft.Azure.Monitor","type":"AzureMonitorLinuxAgent"}}]}'
        elif [[ "$TEST_CASE" == windows ]]; then
          printf '%s\n' '{"value":[{"properties":{"publisher":"Microsoft.Azure.Monitor","type":"AzureMonitorWindowsAgent","provisioningState":"Failed"}}]}'
        else
          printf '%s\n' '{"value":[{"properties":{"publisher":"Microsoft.Azure.Monitor","type":"AzureMonitorLinuxAgent","provisioningState":"Creating"}}]}'
        fi ;;
      *'dataCollectionRuleAssociations?'*)
        if [[ "$TEST_CASE" != multiple && "$TEST_CASE" != denied-rule && "$TEST_CASE" != denied-page ]]; then
          printf '%s\n' '{"value":[]}'
        elif [[ "$*" == *skiptoken* ]]; then
          if [[ "$TEST_CASE" == denied-page ]]; then printf 'Fixture: Forbidden\n' >&2; exit 1; fi
          printf '{"value":[{"name":"workload-events","properties":{"dataCollectionRuleId":"%s/dcr-fixture-events"}},{"name":"configuration-endpoint","properties":{"dataCollectionEndpointId":"/fixture/dce-private"}}]}\n' "$TEST_RULES"
        else
          printf '{"nextLink":"https://management.azure.com/fixture/dataCollectionRuleAssociations?skiptoken=page2","value":[{"name":"inherited-baseline","properties":{"dataCollectionRuleId":"%s/dcr-fixture-baseline"}}]}\n' "$TEST_RULES"
        fi ;;
      *'dcr-fixture-baseline?'*)
        if [[ "$TEST_CASE" == denied-rule ]]; then printf 'Fixture: Forbidden\n' >&2; exit 1; fi
        printf '%s\n' '{"properties":{"destinations":{"logAnalytics":[{"name":"shared","workspaceResourceId":"/fixture/law-alz"}],"azureMonitorMetrics":{"name":"baseline-metrics"}}}}' ;;
      *'dcr-fixture-events?'*)
        printf '%s\n' '{"properties":{"destinations":{"logAnalytics":[{"name":"app","workspaceResourceId":"/fixture/law-events"},{"name":"second","workspaceResourceId":"/fixture/law-events-secondary"}]}}}' ;;
      *'$expand=instanceView'*) printf '%s\n' "$TEST_VM_MODEL" ;;
      *) printf 'Unexpected Azure read: %s\n' "$*" >&2; exit 99 ;;
    esac ;;
  *) printf 'Unexpected Azure command: %s\n' "$*" >&2; exit 99 ;;
esac
'''


class CheckVMTest(unittest.TestCase):
    def run_checker(self, scenario='default', *, selector=None, identity=None, guide_block=None):
        extension = ''
        if selector is not None:
            name, value = selector
            extension = json.dumps({'value': [{'properties': {
                'publisher': 'Microsoft.Azure.Monitor', 'type': 'AzureMonitorLinuxAgent',
                'provisioningState': 'Succeeded', 'settings': {'authentication': {'managedIdentity': {
                    'identifier-name': name, 'identifier-value': value,
                }}},
            }}]})
        vm_model = {
            'identity': {'type': 'SystemAssigned'} if identity is None else identity,
            'properties': {'instanceView': {'statuses': [{'code': 'PowerState/running'}]}},
        }
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            vm_name = FIXTURE_WIN if scenario == 'windows' else FIXTURE_LINUX
            config_dir = root / 'fixture profile'
            config_dir.mkdir()
            stub = root / 'az'
            stub.write_text(AZ_STUB)
            stub.chmod(0o700)
            log = root / 'calls'
            command = (['bash', '-c', guide_block] if guide_block is not None else
                       ['bash', 'lab/check-vm.sh', FIXTURE_RG, vm_name])
            result = subprocess.run(
                command, cwd=EPISODE,
                env={**os.environ, 'PATH': f'{root}{os.pathsep}{os.environ["PATH"]}',
                     'AZ_CALL_LOG': str(log), 'AZURE_CONFIG_DIR': str(config_dir),
                     'RG': FIXTURE_RG, 'WIN_VM': FIXTURE_WIN, 'LINUX_VM': FIXTURE_LINUX,
                     'TEST_CONFIG_DIR': str(config_dir), 'TEST_CASE': scenario,
                     'TEST_RG': FIXTURE_RG, 'TEST_WIN_VM': FIXTURE_WIN, 'TEST_LINUX_VM': FIXTURE_LINUX,
                     'TEST_VM_SCOPE': FIXTURE_VMS,
                     'TEST_RULES': FIXTURE_SCOPE + '/providers/Microsoft.Insights/dataCollectionRules',
                     'TEST_AMA_EXTENSION': extension, 'TEST_VM_MODEL': json.dumps(vm_model)},
                text=True, capture_output=True, check=False, timeout=10,
            )
            return result, log.read_text() if log.exists() else ''

    def test_guide_checker_commands_use_the_selected_group_and_pair(self):
        guide = (EPISODE / 'README.md').read_text()
        section = guide.split('## Collect control-plane evidence', 1)[1]
        block = section.split('```bash\n', 1)[1].split('\n```', 1)[0]
        result, calls = self.run_checker(guide_block=block)
        lookups = [call for call in calls.splitlines() if call.startswith('vm show ')]
        self.assertEqual(lookups, [
            f'vm show --resource-group {FIXTURE_RG} --name {vm} --query id --output tsv'
            for vm in (FIXTURE_WIN, FIXTURE_LINUX)
        ])
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stderr, '')
        for vm in (FIXTURE_WIN, FIXTURE_LINUX):
            self.assertIn(f'{FIXTURE_VMS}/{vm}', result.stdout)

    def test_pending_extension_leaves_data_health_unverified_without_guest_command(self):
        result, calls = self.run_checker()
        with self.subTest('no remote guest execution'):
            self.assertNotIn('run-command', calls)
            self.assertEqual(result.returncode, 0, result.stderr)
        with self.subTest('no inference of silence from Creating'):
            self.assertIn('extension Creating', result.stdout)
            self.assertNotIn('BREAK', result.stdout)
            self.assertIn('Ingestion not checked', result.stdout)

    def test_windows_failed_extension_is_provisioning_evidence_only(self):
        result, calls = self.run_checker('windows')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('AzureMonitorWindowsAgent extension Failed (provisioning only', result.stdout)
        self.assertNotIn('run-command', calls)
        self.assertIn('Ingestion not checked', result.stdout)

    def test_missing_provisioning_state_is_unknown_not_complete(self):
        result, _ = self.run_checker('unknown-state')
        self.assertEqual(result.returncode, 1)
        self.assertIn('UNKNOWN: AzureMonitorLinuxAgent extension provisioning state not returned', result.stdout)

    def test_lists_associations_across_pages_with_every_destination(self):
        result, calls = self.run_checker('multiple')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('skiptoken=page2', calls)
        for item in ('inherited-baseline', 'workload-events', 'configuration-endpoint', '/fixture/dce-private',
                     'dcr-fixture-baseline', 'dcr-fixture-events', '"/fixture/law-alz"', '"/fixture/law-events"',
                     '"/fixture/law-events-secondary"', 'baseline-metrics'):
            with self.subTest(item=item):
                self.assertIn(item, result.stdout)

    def test_unreadable_rule_is_unknown_without_hiding_other_destinations(self):
        result, _ = self.run_checker('denied-rule')
        self.assertEqual(result.returncode, 1)
        self.assertIn('UNKNOWN: destinations for dcr-fixture-baseline', result.stdout)
        self.assertIn('"/fixture/law-events-secondary"', result.stdout)

    def test_incomplete_association_list_is_not_reported_as_empty(self):
        result, _ = self.run_checker('denied-page')
        self.assertEqual(result.returncode, 1)
        self.assertIn('UNKNOWN: could not list all associations', result.stdout)
        self.assertNotIn('No data collection rule or endpoint associations', result.stdout)

    def test_configured_identity_mismatch_is_visible_without_claiming_guest_auth(self):
        result, _ = self.run_checker(selector=('mi_res_id', AMA_ID), identity={
            'type': 'UserAssigned', 'userAssignedIdentities': {APP_ID: {}},
        })
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('id-fixture-ama', result.stdout)
        self.assertIn('not assigned on the VM model', result.stdout)
        self.assertIn('Guest sign-in not tested', result.stdout)

    def test_identity_resource_id_matches_case_insensitively(self):
        result, _ = self.run_checker(selector=('mi_res_id', AMA_ID), identity={
            'type': 'UserAssigned', 'userAssignedIdentities': {AMA_ID.upper(): {}},
        })
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('matches an identity on the VM model', result.stdout)

    def test_ama_guid_selectors_match_their_vm_fields_case_insensitively(self):
        identity = {'type': 'SystemAssigned, UserAssigned', 'userAssignedIdentities': {
            APP_ID: {},
            AMA_ID: {'clientId': CLIENT_ID.upper(), 'principalId': PRINCIPAL_ID.upper()},
        }}
        for selector in ('client_id', CLIENT_ID), ('object_id', PRINCIPAL_ID):
            with self.subTest(selector=selector[0]):
                result, calls = self.run_checker(selector=selector, identity=identity)
                self.assertIn(f'AMA names {selector[1]}; matches an identity on the VM model', result.stdout)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertIn('Guest sign-in not tested', result.stdout)
                self.assertNotIn('run-command', calls)

    def test_ama_guid_selectors_do_not_match_the_other_vm_field(self):
        identity = {'type': 'UserAssigned', 'userAssignedIdentities': {
            AMA_ID: {'clientId': CLIENT_ID, 'principalId': PRINCIPAL_ID},
        }}
        for selector in ('client_id', PRINCIPAL_ID), ('object_id', CLIENT_ID):
            with self.subTest(selector=selector[0]):
                result, _ = self.run_checker(selector=selector, identity=identity)
                self.assertIn(f'AMA names {selector[1]}; not assigned on the VM model', result.stdout)
                self.assertEqual(result.returncode, 0, result.stderr)

    def test_user_assigned_selector_does_not_match_a_system_assigned_identity(self):
        result, _ = self.run_checker(selector=('object_id', PRINCIPAL_ID), identity={
            'type': 'SystemAssigned', 'principalId': PRINCIPAL_ID,
        })
        self.assertIn(f'AMA names {PRINCIPAL_ID}; not assigned on the VM model', result.stdout)
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_incomplete_vm_identity_metadata_is_unknown_not_a_mismatch(self):
        cases = (
            ('client ID missing', ('client_id', CLIENT_ID), {'type': 'UserAssigned', 'userAssignedIdentities': {
                APP_ID: {'clientId': PRINCIPAL_ID}, AMA_ID: {'principalId': PRINCIPAL_ID},
            }}),
            ('object ID null', ('object_id', PRINCIPAL_ID), {'type': 'UserAssigned', 'userAssignedIdentities': {
                APP_ID: {'principalId': CLIENT_ID}, AMA_ID: {'principalId': None},
            }}),
            ('object ID empty', ('object_id', PRINCIPAL_ID), {'type': 'UserAssigned', 'userAssignedIdentities': {
                AMA_ID: {'principalId': ''},
            }}),
            ('assignment map not returned', ('mi_res_id', AMA_ID), {'type': 'UserAssigned'}),
            ('identity metadata not returned', ('client_id', CLIENT_ID), {}),
        )
        for reason, selector, identity in cases:
            with self.subTest(reason=reason):
                result, _ = self.run_checker(selector=selector, identity=identity)
                self.assertIn(f'UNKNOWN: AMA names {selector[1]}', result.stdout)
                self.assertNotIn('not assigned on the VM model', result.stdout)
                self.assertEqual(result.returncode, 1)
                self.assertEqual(result.stderr, '')
                self.assertIn('Ingestion not checked', result.stdout)

    def test_missing_selector_value_is_unknown_not_a_mismatch(self):
        result, _ = self.run_checker(selector=('client_id', None), identity={
            'type': 'UserAssigned', 'userAssignedIdentities': {AMA_ID: {'clientId': CLIENT_ID}},
        })
        self.assertIn('UNKNOWN: could not compare the AMA identity selector', result.stdout)
        self.assertNotIn('not assigned on the VM model', result.stdout)
        self.assertEqual(result.returncode, 1)


if __name__ == '__main__':
    unittest.main()
