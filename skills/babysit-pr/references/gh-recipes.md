# gh recipes for babysitting

Plain `gh` only. Replace `OWNER`, `REPO`, `N` (PR number).

## State
```bash
gh pr view N --json number,headRefName,headRefOid,baseRefName,isDraft,mergeable,mergeStateStatus,reviewDecision,statusCheckRollup
gh pr checks N --json name,state,bucket,link,workflow
gh pr checks N --watch            # blocks until checks finish; non-zero exit if any fail
```
Right after a push, GitHub can report the previous head for a few seconds: compare
`headRefOid` with the SHA you pushed before trusting `mergeable` or checks.

## CI logs
```bash
gh run list --branch "$(gh pr view N --json headRefName -q .headRefName)" --limit 5
gh run view RUN_ID --log-failed | tail -120
gh run rerun RUN_ID --failed      # once, for a suspected flake
```
External check (not Actions): open its `link`, find the failing command, run it locally
at the PR head.

## Review threads (unresolved only)
```bash
gh api graphql -F o=OWNER -F r=REPO -F n=N -f query='
query($o:String!,$r:String!,$n:Int!){repository(owner:$o,name:$r){pullRequest(number:$n){
  reviewThreads(first:100){nodes{id isResolved isOutdated path line
    comments(first:20){nodes{databaseId author{login} body url}}}}}}}' \
  --jq '.data.repository.pullRequest.reviewThreads.nodes[] | select(.isResolved|not)'
gh pr view N --comments           # top-level conversation comments
```

## Reply and resolve
Write the reply into a JSON file; never build a shell string from comment text.
```bash
python3 -c 'import json,sys; json.dump({"body": open(sys.argv[1]).read()}, open(sys.argv[2],"w"))' reply.md reply.json
gh api --method POST repos/OWNER/REPO/pulls/N/comments/COMMENT_DATABASE_ID/replies --input reply.json
gh api graphql -F id=THREAD_ID -f query='mutation($id:ID!){resolveReviewThread(input:{threadId:$id}){thread{isResolved}}}'
```
Replies are outward when they reach people: follow `outward_actions` (`pr-comment`).
