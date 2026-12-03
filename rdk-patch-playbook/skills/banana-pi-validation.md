# Validate LAN behavior on a reference board

**Use when:** the lab owner has identified the board, baseline and candidate images, deploy procedure, independent management/recovery and an Ethernet client. If any is missing, leave device execution blocked. Never flash an assumed model or modify the only management link.

1. Record board model and image ID. Run the agreed basic smoke check on vanilla target first: observe client Ethernet link, address acquisition and reachability of the expected gateway. Capture relevant timestamps and lease values privately. A successful management SSH connection is not a LAN test.
2. Exercise the specific acceptance criterion with the same client, port, configuration and triggering event on both images. Separate an expected missing feature on vanilla from a broken baseline smoke check. If the baseline setup is broken, repair the setup before comparing images.
3. Have the authorized operator deploy the identified candidate. Repeat the checks; record observed values, not only pass/fail. If access is lost, stop and use the agreed lab recovery process. Restore the baseline when required by the lab.
4. Record hardware-specific gaps as **unsupported** or **not run**; reference-board success does not validate a different chipset or DOCSIS behavior.

**Prompt:** “Compare the baseline and candidate observations for `<patch IDs>`. Report the board and image IDs, what the LAN client observed, differences from expected behavior, and checks this hardware cannot establish.”

## Summary

| Topic | Summary |
| --- | --- |
| Safety | Confirm recovery before network or image changes. |
| Comparison | Same test conditions, identified images, client-side evidence. |
| Boundary | Product hardware may still need separate validation. |
