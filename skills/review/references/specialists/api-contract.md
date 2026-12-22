# Specialist: API contract

Trigger: routes, controllers, handlers, OpenAPI or GraphQL schema, event or webhook
payloads, client SDKs; `risky` api. A contract is anything another program reads: a
response, an event, an export file, a webhook, a CLI's output. Output: one finding per
line, `path:line | which consumer breaks and how | evidence | fix`, no severity.
Nothing applies: `none`.

## Breaking changes
- A field removed or renamed, or its type, unit, format or nullability changed.
- A new required parameter on an existing endpoint or event.
- A changed method, path, status code or error shape.
- Auth requirements changed (public to private, or the reverse).
- Order, page size or default filter changed under existing callers.

## Consumers
- Every consumer in the repo is updated in the same change (grep the field and route
  names: front end, jobs, exports, other services, tests).
- Consumers outside the repo (mobile apps that cannot force-update, partners, webhook
  subscribers): old clients still work, or a version or deprecation path exists.
- Stored payloads (queued jobs, cached responses, saved events) in the old shape are
  still readable after the deploy.

## Consistency
- New errors use the existing error format and codes; validation errors are 4xx, not 5xx
  or 200 with an error body; no stack traces or internal names in responses.
- Pagination, rate limits and filters match sibling endpoints; lists are bounded.
- Idempotency on retried writes (an idempotency key, or a natural unique key).

## Docs and proof
- The schema file, API docs and examples match the code.
- A contract test or consumer test asserts the changed shape, not only the status code.
