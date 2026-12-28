# Episode 6: AMA, DCRs and DCR associations

- [script.md](script.md): full script with screen directions
- [lab/](lab): the demo environment in Bicep
- [queries/demo.kql](queries/demo.kql): queries used on screen
- [media/](media): diagrams as SVG sources and PNG exports, and the thumbnail
- [description.md](description.md): video description, ready to paste

## Run the lab

You need Owner or Contributor on a test subscription. The lab creates two small VMs with no inbound access, a NAT gateway for outbound traffic, a workspace and three data collection rules. **It costs money while it runs, so delete it the same day.**

Use one terminal for all of these steps. The second deployment must send the same password as the first.

1. Set a throwaway password. You never need to type it again:

   ```bash
   export LAB_ADMIN_PASSWORD="$(openssl rand -base64 24)aA1!"
   ```

2. Deploy the VMs, agents and rules, with nothing connected yet:

   ```bash
   az deployment sub create --name ep06 --location eastus --parameters lab/main.bicepparam
   ```

3. Check which rules the Windows agent has downloaded:

   ```bash
   az vm run-command invoke -g rg-ep06-ama-dcr -n vm-ep06-win --command-id RunPowerShellScript --query "value[0].message" -o tsv --scripts "Get-ChildItem 'C:\WindowsAzure\Resources\AMADataStore.*\mcs\configchunks\*' -ErrorAction SilentlyContinue | Format-Table Name, Length, LastWriteTime"
   ```

   Expect no files, because nothing links the VM to a rule yet. This result hasn't been confirmed in a deployed lab.

4. Connect the machines to the rules:

   ```bash
   ASSOCIATE_RULES=true az deployment sub create --name ep06 --location eastus --parameters lab/main.bicepparam
   ```

5. Wait about five minutes, then run the command from step 3 again. Expect files in the list this time. If there are none, wait and retry before troubleshooting.

6. Create test events:

   ```bash
   az vm run-command invoke -g rg-ep06-ama-dcr -n vm-ep06-win --command-id RunPowerShellScript --scripts "eventcreate /L APPLICATION /SO EP06 /T ERROR /ID 100 /D 'EP06 keep me'; eventcreate /L APPLICATION /SO EP06 /T ERROR /ID 999 /D 'EP06 drop me'"
   ```

   ```bash
   az vm run-command invoke -g rg-ep06-ama-dcr -n vm-ep06-linux --command-id RunShellScript --scripts "logger -p user.err 'EP06 hello from Linux'"
   ```

7. Run the queries in [queries/demo.kql](queries/demo.kql) against the `log-ep06` workspace.

8. Clean up:

   ```bash
   az group delete --name rg-ep06-ama-dcr
   ```

To disconnect a machine again, delete its association. Redeploying with `ASSOCIATE_RULES=false` leaves existing associations in place.
