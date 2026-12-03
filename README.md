# KAVIA Playbook

This repository is a collection of reusable skills and workflows you can bring into a KAVIA session. Each folder is a separate use case. A **skill** gives KAVIA instructions for one task; a **workflow** organizes tasks into a sequence you can follow.

## Start here

Browse the folders in this repository and open the `README.md` for the use case you want to try. That README explains what the playbook does, what you need, and which skills and workflows to use. You can use one guide on its own without setting up the whole playbook.

## How to use this playbook

Open **your own project** in VS Code, not this catalog. Choose the option that fits your session:

- **Try a skill once:** attach its guide to KAVIA Chat and say, “Use this guide for this conversation.” No persistent setup is needed.
- **Save skills for your project:** copy the GitHub URL of the use-case folder. Select **Act** in KAVIA Chat, replace `<use-case-folder-URL>` below, and paste the prompt.

  ```text
  Create reusable project skills from <use-case-folder-URL>. Read the use-case README and create one skill per skill guide, preserving its instructions. Skip identical skills and ask before replacing any that differ. Set up skills only; do not run workflows or change project source code. List the skills created or skipped and tell me how to verify them.
  ```

  If offered a save scope, choose **Project**. Check the skill selector against the guides in the use-case folder. If chat cannot open the URL, attach the README and guides instead.
- **Use a workflow:** follow the use-case README to select a workflow. To use it in your project, copy its file from `<use-case>/.kavia/workflows/` into `.kavia/workflows/` at your project root. Check that it appears in the workflow catalog before running it. Creating skills does not run or install workflows.

## Adding a use case

Create a top-level folder with its own `README.md`. Keep skill guides in `<use-case>/skills/` and workflows in `<use-case>/.kavia/workflows/`, not in a shared workflow directory at the catalog root. Document prerequisites, examples, and task-specific prompts in the use-case README. Keep project data in your private workspace.

## Summary

| Topic | Summary |
| --- | --- |
| Choose | Start with the README in the folder that matches your task. |
| Skills | Try a guide in one conversation or save it as a project skill. |
| Workflows | Bring the selected workflow into your workspace when you are ready to use it. |
