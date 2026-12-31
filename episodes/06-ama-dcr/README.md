# Episode 6: AMA, DCRs and DCR associations

- [script.md](script.md): full script with screen directions
- [lab/](lab): two test VMs, and the rule that adds events and syslog, in Bicep
- [queries/demo.kql](queries/demo.kql): queries used on screen
- [media/](media): diagrams as SVG sources and PNG exports, and the thumbnail
- [description.md](description.md): video description, ready to paste

## Before you start

This lab builds on episodes 4 and 5. You need:

- A subscription in **Landing zones > Online**, so its policies add the agent and the standard rules to new VMs.
- The landing zone's shared workspace, and its resource ID.
- Owner or Contributor on the subscription, and permission to link rules to the workspace.

**It costs money while it runs, so delete it the same day.** The lab creates two small VMs with no inbound access, and a NAT gateway for outbound traffic. Stopping the VMs doesn't stop the charges for the NAT gateway, public IP and disks.

**What has been tested:** the Linux and Windows steps, on December 30, 2026, with one VM of each connected by landing zone policy. The VMs had the same settings as this lab, but this exact two-VM deployment has only had a what-if.

## Run the lab

Commands use `eastus`. Use your workspace's region if it's different. Before each deployment, run the same command with `what-if` instead of `create` and check the result.

1. Set a throwaway password. You never need to type it again:

   ```bash
   export LAB_ADMIN_PASSWORD="$(openssl rand -base64 24)aA1!"
   ```

2. Create the VMs. They have no agent and no rules:

   ```bash
   az deployment sub create --name ep06-vms --location eastus --parameters lab/main.bicepparam
   ```

3. Wait for policy to connect them. In our tests, that took about 12 minutes on Linux and 14 to 17 on Windows. Run the first query in [queries/demo.kql](queries/demo.kql) until both VMs have a heartbeat. If the extension still says "Creating", trust the heartbeat.

4. Copy the settings file, then set `workspaceResourceId` in the copy. Git ignores it, so your IDs stay private:

   ```bash
   cp lab/events-rule.bicepparam lab/events-rule.local.bicepparam
   ```

5. Create the new rule without linking it to anything:

   ```bash
   az deployment sub create --name ep06-rule --location eastus --parameters lab/events-rule.local.bicepparam
   ```

6. Write a message to the Linux VM's own log. Run Command took from 20 seconds to more than 5 minutes in our tests:

   ```bash
   az vm run-command invoke -g rg-ep06-ama-dcr -n vm-ep06-linux --command-id RunShellScript --query "value[0].message" -o tsv --scripts "logger -p user.err 'EP06 before the rule'; grep EP06 /var/log/syslog | tail -n 1"
   ```

7. Wait five minutes, then run the second query. Expect heartbeats and performance data, and 0 rows in `Syslog`.

8. Link the VMs to the rule:

   ```bash
   ASSOCIATE_RULE=true az deployment sub create --name ep06-rule --location eastus --parameters lab/events-rule.local.bicepparam
   ```

9. Check that the Linux agent has the rule. Repeat until you see `10-azuremonitoragent-omfwd.conf`, which turns on syslog forwarding:

   ```bash
   az vm run-command invoke -g rg-ep06-ama-dcr -n vm-ep06-linux --command-id RunShellScript --query "value[0].message" -o tsv --scripts "ls /etc/rsyslog.d; ls /etc/opt/microsoft/azuremonitoragent/config-cache/configchunks"
   ```

10. Send three messages. The rule should keep only the first:

    ```bash
    az vm run-command invoke -g rg-ep06-ama-dcr -n vm-ep06-linux --command-id RunShellScript --query "value[0].message" -o tsv --scripts "logger -p user.err 'EP06 keep me'; logger -p user.err 'EP06 drop me'; logger -p user.info 'EP06 too quiet'; grep EP06 /var/log/syslog | tail -n 3"
    ```

11. Create three Windows events. The rule should keep only 100:

    ```bash
    az vm run-command invoke -g rg-ep06-ama-dcr -n vm-ep06-win --command-id RunPowerShellScript --scripts "eventcreate /L APPLICATION /SO EP06 /T ERROR /ID 100 /D 'EP06 keep me'; eventcreate /L APPLICATION /SO EP06 /T ERROR /ID 999 /D 'EP06 drop me'; eventcreate /L APPLICATION /SO EP06 /T INFORMATION /ID 101 /D 'EP06 too quiet'"
    ```

12. Wait five minutes, then run queries 3 and 4.

| Message | Expected | Why |
|---|---|---|
| `EP06 before the rule` | Missing | Nothing asked for syslog yet |
| `EP06 keep me` | Arrives | An error, and no filter matches it |
| `EP06 drop me` | Missing | The rule's `transformKql` filter drops it |
| `EP06 too quiet` | Missing | It's an info message, and the rule collects warning and above |

## Clean up

Delete the VMs first, which also removes their links to the rule. Then delete the rule. The landing zone and its workspace stay:

```bash
az group delete --name rg-ep06-ama-dcr
```

```bash
az group delete --name rg-ep06-events-rule
```

Data already in the workspace stays until its retention period ends.

To disconnect a VM without deleting it, delete its `dcra-ep06-events` association. Redeploying with `ASSOCIATE_RULE=false` leaves existing associations in place.
