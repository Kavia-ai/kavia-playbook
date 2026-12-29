# Prevent secret pushes

Configure GitHub's native leak prevention for a repository or organization and
prove it works. This guide is GitHub-only: Secret Protection, push protection,
delegated bypass, and branch protection. It does not rotate exposed secrets;
the credential owners do that as a separate handoff.

## When to use

- A repository has no push protection or only partial coverage.
- A new repository or organization needs a security baseline.
- A secret reached the repository and the team needs the preventive controls
  verified.

## Procedure

1. **Inventory.** For each repository record: Secret Protection status, secret
   scanning, push protection, AI-detected passwords, non-provider patterns,
   validity checks, delegated bypass, and branch protection (required reviews,
   required checks, admin enforcement). Use the repository settings page or
   `gh api repos/OWNER/REPO --jq '.security_and_analysis, .permissions'`.
2. **Enable repository controls.** With repository admin approval set:
   - Secret scanning: enabled
   - Push protection: enabled
   - AI-detected passwords: enabled
   - Non-provider patterns: enabled
   - Validity checks: enabled

   Example (repository admin):

   ```bash
   gh api -X PATCH repos/OWNER/REPO \
     -f 'security_and_analysis[secret_scanning_push_protection][status]=enabled'
   ```

   For a fleet, use an organization security configuration so current and
   future repositories inherit the same settings. Organization owners must
   apply that configuration.
3. **Control bypasses.** Turn on delegated bypass and name a small security
   reviewer group. Without it, any writer can bypass a block by selecting a
   reason. Bypasses create alerts; review them like any other finding.
4. **Protect the default branch.** Require pull-request review and disallow
   direct pushes, including for admins. A required check is useful only if the
   check exists; push protection itself is the push-time control.
5. **Fix repository hygiene.** Ignore `.env` and `.env.*`, with explicit
   exceptions for placeholder-only `.env.example` or `.env.sample` files.
   Replace real values in sample files with placeholders. Never put a real key
   in a sample, test fixture, or documentation.
6. **Prove the block.** On a scratch branch, attempt to push a fake secret in a
   supported format and require GitHub to reject it. Use public test values
   from provider documentation (for example, a Stripe test-mode key or a Slack
   incoming-webhook example). Do not use a real credential, and delete the
   branch afterward. Record the exact error text and the pattern it matched.
   Note: not every secret-looking string is blocked. Choose a supported format
   and a newly created branch. A push containing a secret that already has an
   alert, or a very large push, may not be blocked.
7. **Handle a real exposure.** If an alert or review finds a live secret, do
   not put the value in a ticket or chat. Notify the credential owner to revoke
   and rotate it, resolve the alert with the correct reason, and record the
   follow-up. History rewriting is a separate decision; it does not replace
   rotation.

## Output

- Settings inventory with gaps and owners.
- Approved configuration changes (repository and organization).
- Canary-test evidence: branch, detected pattern, block message, cleanup.
- Handoff record for any exposed secret, with the alert number and owner.

## Boundaries

- Do not rotate credentials in this skill.
- Do not bypass a block without an approved reason and a reviewer.
- Do not claim a secret is safe because it was removed from the file or the
  history.
