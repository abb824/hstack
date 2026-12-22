# Specialist: security

Trigger: auth, sessions, roles, permissions, middleware, uploads, webhooks, crypto, input
parsing; `risky` auth, permissions. File only findings with a named concrete harm: data
exposed to a role or the public, an action a role must not take, a leaked secret,
injection, data loss, abuse of spend. Output: one finding per line,
`path:line | harm, for which role | evidence | fix`, no severity. Nothing applies: `none`.

## Who may do what
- Every new or changed route, action and job checks authentication and the role; deny
  is the default.
- Object access checks ownership or tenant, not only the role: change an ID in a URL,
  body or export filter and see what comes back.
- List, detail, search, export and file download of one object each resolve it through
  their own path; check each one.
- Ownership re-checked against the current role on every read (a downgraded user loses
  access after the next sign-in).
- A user cannot raise their own role or join another tenant through invite, profile or
  settings flows.
- Error pages and empty states do not leak names, counts or links the role must not see.

## Untrusted input
- Validated at the boundary (schema, types, size): bodies, query params, headers, files.
- No user value reaches SQL, shell commands, templates, file paths, redirects or outbound
  URLs without parameters, escaping or an allow-list.
- Webhooks verify the signature before parsing; uploads check type, size and content.
- No raw-HTML escape hatch fed with user content; no deserialization of untrusted data.

## Secrets and crypto
- No secret in code, logs, error messages, URLs or client bundles.
- Tokens: unpredictable randomness, expiry checked, constant-time comparison.
- Passwords hashed with a slow salted algorithm; no home-made crypto.

## Sessions
- Sign-in, sign-out, identity switch and password reset rotate or end the session.
- Callback flows check their one-time state value before touching the session.
