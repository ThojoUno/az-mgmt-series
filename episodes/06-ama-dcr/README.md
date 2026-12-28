# Episode 6: AMA, DCRs and DCR associations

- [script.md](script.md): full script with screen directions
- [lab/](lab): the demo environment in Bicep
- [queries/demo.kql](queries/demo.kql): queries used on screen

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

3. Connect the machines to the rules:

   ```bash
   ASSOCIATE_RULES=true az deployment sub create --name ep06 --location eastus --parameters lab/main.bicepparam
   ```

4. Create test events:

   ```bash
   az vm run-command invoke -g rg-ep06-ama-dcr -n vm-ep06-win --command-id RunPowerShellScript --scripts "eventcreate /L APPLICATION /SO EP06 /T ERROR /ID 100 /D 'EP06 keep me'; eventcreate /L APPLICATION /SO EP06 /T ERROR /ID 999 /D 'EP06 drop me'"
   ```

   ```bash
   az vm run-command invoke -g rg-ep06-ama-dcr -n vm-ep06-linux --command-id RunShellScript --scripts "logger -p user.err 'EP06 hello from Linux'"
   ```

5. Clean up:

   ```bash
   az group delete --name rg-ep06-ama-dcr
   ```

To disconnect a machine again, delete its association. Redeploying with `ASSOCIATE_RULES=false` leaves existing associations in place.
