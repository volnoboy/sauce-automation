#!/usr/bin/env bash
set -euo pipefail

case "${1:-}" in
  resolve)
    event=$(jq -r '.workflow_run.event' "$GITHUB_EVENT_PATH")
    sha=$(jq -r '.workflow_run.head_sha' "$GITHUB_EVENT_PATH")
    run_id=$(jq -r '.workflow_run.id' "$GITHUB_EVENT_PATH")
    mode=skip
    number=
    base=

    if [[ "$event" == push ]]; then
      branch=$(jq -r '.workflow_run.head_branch' "$GITHUB_EVENT_PATH")
      if [[ "$branch" == main || "$branch" == master ]]; then
        current=$(gh api "repos/$GITHUB_REPOSITORY/git/ref/heads/$branch" --jq '.object.sha')
        if [[ "$current" == "$sha" ]]; then mode=main; fi
      fi
    elif [[ "$event" == pull_request ]]; then
      number=$(jq -r '.workflow_run.pull_requests[0].number // empty' "$GITHUB_EVENT_PATH")
      if [[ -z "$number" ]]; then
        head_repo=$(jq -r '.workflow_run.head_repository.full_name' "$GITHUB_EVENT_PATH")
        head_branch=$(jq -r '.workflow_run.head_branch' "$GITHUB_EVENT_PATH")
        number=$(gh api --paginate --slurp "repos/$GITHUB_REPOSITORY/pulls?state=all&per_page=100" |
          jq -r --arg sha "$sha" --arg repo "$head_repo" --arg branch "$head_branch" '[.[][] | select(.head.sha == $sha and .head.repo.full_name == $repo and .head.ref == $branch and (.base.ref == "main" or .base.ref == "master"))] | sort_by(.updated_at) | reverse | .[0].number // empty')
      fi
      if [[ "$number" =~ ^[0-9]+$ ]]; then
        pr=$(gh api "repos/$GITHUB_REPOSITORY/pulls/$number")
        state=$(jq -r '.state' <<< "$pr")
        head=$(jq -r '.head.sha' <<< "$pr")
        base=$(jq -r '.base.ref // empty' <<< "$pr")
        if [[ "$state" == closed ]]; then
          mode=cleanup
        elif [[ "$head" == "$sha" ]]; then
          mode=pr
        fi
      fi
    fi

    if [[ "$mode" == main || "$mode" == pr ]]; then
      artifact=$(gh api "repos/$GITHUB_REPOSITORY/actions/runs/$run_id/artifacts" --jq '.artifacts[] | select(.name == "allure-results" and .expired == false) | .id')
      if [[ -z "$artifact" ]]; then mode=skip; fi
    fi
    printf 'mode=%s\nnumber=%s\nbase=%s\n' "$mode" "$number" "$base" >> "$GITHUB_OUTPUT"
    echo "Report destination: $mode"
    ;;

  collect)
    if [[ "$REPORT_MODE" == cleanup && ! "$PR_NUMBER" =~ ^[0-9]+$ ]]; then
      echo "Invalid PR number" >&2
      exit 1
    fi
    gh auth setup-git
    state="$RUNNER_TEMP/allure-state"
    site="$RUNNER_TEMP/site"
    mkdir -p "$state" "$site"
    git -C "$state" init -q
    git -C "$state" remote add origin "https://github.com/$GITHUB_REPOSITORY.git"
    branch=gh-pages
    if [[ -z "$(git -C "$state" ls-remote --heads origin "refs/heads/$branch")" ]]; then
      if [[ "$REPORT_MODE" == cleanup ]]; then
        echo "No publishing branch exists yet."
        exit 0
      fi
      echo "Publishing branch was not found." >&2
      exit 1
    fi
    git -C "$state" fetch -q --depth=1 origin "$branch"
    git -C "$state" checkout -q -B "$branch" FETCH_HEAD

    if [[ "$REPORT_MODE" == cleanup ]]; then
      rm -rf "$state/pr-$PR_NUMBER"
      git -C "$state" add -A
      if ! git -C "$state" diff --cached --quiet; then
        git -C "$state" -c user.name='github-actions[bot]' -c user.email='41898282+github-actions[bot]@users.noreply.github.com' commit -q -m "Remove Allure preview for PR $PR_NUMBER"
        git -C "$state" push -q origin "HEAD:refs/heads/$branch"
      fi
    fi
    git -C "$state" archive HEAD | tar -x -C "$site"
    echo "ready=true" >> "$GITHUB_OUTPUT"
    ;;

  *)
    echo "Usage: $0 {resolve|collect}" >&2
    exit 1
    ;;
esac
