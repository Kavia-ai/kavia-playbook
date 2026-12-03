# KAVIA Playbook

This catalog collects reusable skills and workflows for KAVIA. A **skill** gives KAVIA instructions for one task; a **workflow** organizes tasks into a sequence. Each top-level playbook folder is a separate use case with its own README, guides, and workflows.

## Start here

Open the folder that matches your task and read its `README.md`. To try a skill without saving it, follow the use case’s worked example or attach one guide to a KAVIA session and ask it to use that guide for your current task only.

## How to use this playbook

1. Install the [KAVIA extension for VS Code](https://marketplace.visualstudio.com/items?itemName=kavia-ai.kavia-chat) if needed. Open **your own project** in VS Code, not this public catalog, and sign in to KAVIA.
2. Open the **Task** tab. Replace `<use-case-folder-URL>` below with the GitHub link to the folder you chose, then submit the prompt.

   ```text
   Set up every skill and workflow from <use-case-folder-URL> in my current project.
   Read that use case’s README and inventory its skill guides and .kavia/workflows/ files. Do not import other use cases or treat the skills index as a skill.
   Create one reusable project skill per guide, preserving its instructions. Install each workflow in .kavia/workflows/ at my open project root, preserving its filename, YAML header, and contents.
   Perform the setup, not just a plan. Skip identical items. Ask before replacing anything different; leave unrelated items alone. Do not run workflows, execute examples, or edit application code.
   When finished, list the skills you created and the workflows you installed. List items that were already present or unresolved separately. Compare the result with the source inventory. If an input is unreadable or an installed item is not discoverable, say which one.
   ```

3. If offered a save scope, choose **Project**. KAVIA lists the skills it created when setup finishes. To check what is available now, ask in the **Task** tab:

   - **Workflows:** “List the workflows available in this project. Do not run them.”
   - **Skills:** “List the skills available in this project.”

**If the Task cannot read the URL:** download the selected folder and provide its README, skill guides, and workflow files as inputs. Include the hidden `.kavia/workflows/` directory; the skill guides alone are not the whole playbook.

**If an expected item is missing from the list:** give KAVIA its name in the Task tab and ask, “Why is this item missing from the available list? Compare this project with the playbook and report what you find without changing anything.”

## Adding a use case

Create a top-level folder with its own `README.md`. Keep guides in `<use-case>/skills/` and workflows in `<use-case>/.kavia/workflows/`, not in a shared workflow directory at the catalog root. Document prerequisites, examples, and task-specific prompts in the use-case README. Keep project data in your private workspace.

## Summary

| Topic | Summary |
| --- | --- |
| Choose | Start with the README in the folder that matches your task. |
| Try | Use one guide for a single session without saving it. |
| Set up | Submit the Task prompt to install the selected use case’s skills and workflows without running them. |
| Verify | Ask KAVIA in the Task tab to list the available workflows or skills. |
