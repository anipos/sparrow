# Sparrow

![monorail](docs/assets/mascot.png)

Sparrow is a bot runs jobs on Cloud Build events. It subscribes to Cloud Build
events through the Cloud PubSub topic `cloud-builds`, which is available out of
the box.

Sparrow can

- send messages to slack
- rewrite container image tags in Kubernetes manifest files

Sparrow might be helpful if you

- follow Trunk Based Development https://trunkbaseddevelopment.com/
- follow GitOps https://www.weave.works/technologies/gitops/

Sparrow is an alpha project and is subject to change (though it works well on
our specific use case).

## Features

### Send Messages to Slack

Sparrow sends messages to Slack on every Cloud Build event. A slack message
has links to

- Cloud Build page of the build
- GitHub page of the commit

We plan to support

- sending messages to different channels (based on rules)

### Rewrite Container Image Tags in Kubernetes Manifests

Sparrow rewrites container image tags in Kubernetes manifest files on GitHub
by creating pull requests or pushing to master branch.

Sparrow assumes an app

- to have code repository and source repository
- to build container images on every push to the master branch

When a commit is pushed to the code repository's master branch,

1. Cloud Build builds a container image where its tag is git SHA.
1. The event is published to Cloud PubSub.
1. Sparrow rewrites the tag in the config repository and creates a pull request or pushes the change to the master branch.

It should be noted that if you want to bypass creating pull requests and push to the master branch directly,
the branch protection rule needs to be configured correctly that allows bypassing pull requests.
https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/defining-the-mergeability-of-pull-requests/managing-a-branch-protection-rule

Sparrow supports the GitHub repositories connected to the Cloud Build via
GitHub App.

A commit message of tag rewriting contains

- the commit message from the source repository's commit
- the link the source repository's commit on GitHub

Sparrow has many assumptions for tag rewriting to work. We don't have a plan
to support other use cases (code and config repositories are the same for
example) but contributions are welcome.

## Configuration

The behavior of Sparrow is configured by `SPARROW_CONFIG` that points to a path
of a YAML file. For example `SPARROW_CONFIG=/etc/sparrow.yml`.

### Configuration YAML Specification

The sparrow configuration YAML supports the following keys.

```
# Configuration spec version, currently 0.1.
version: 0.1

# `jobs` specifies what jobs to run from Cloud PubSub subscription X of project
# Y.
jobs:
  # Run `Slack` job on events streamed from `project-a`'s Cloud PubSub
  # subscription `slack`. `Slack` job sends messages to slack on every event.
  - class: Slack
    project_id: project-a
    subscription: slack
    class_args:
      # Statuses to notify. (default: QUEUED, WORKING, SUCCESS, FAILURE)
      # FAILURE also covers INTERNAL_ERROR, TIMEOUT and EXPIRED.
      only:
        - SUCCESS
        - FAILURE
      # Slack user (@U024BE7LH) or group (!subteam^SAZ94GDB8) to mention per
      # status.
      mention:
        FAILURE: "@U024BE7LH"

  # Run `GitOps` job on events streamed from `project-b`'s Cloud PubSub
  # subscription `gitops`. `GitOps` updates container image tags on kubernetes
  # manifest files.
  - class: GitOps
    project_id: project-b
    subscription: gitops
    class_args:
      targets:
        # When an event is from repository "org/app1", Sparrow evaluates the ERB
        # template at `overlays/dev/kustomization.yaml.erb` in the
        # configuration repository `org/app1-conf` and writes the evaluated
        # result to `overlays/dev/kustomization.yaml`.
        - source_repo: org/app1
          config_repo: org/app1-conf
          rewrites:
            - name: dev
              erb_path: overlays/dev/kustomization.yaml.erb
              out_path: overlays/dev/kustomization.yaml
              # If set to true, changes are pushed to master branch directly. (default: false)
              bypass_pull_request: true
```

## Deployment

You can deploy Sparrow using Docker. Docker image is available at
https://github.com/anipos/sparrow/pkgs/container/sparrow.

Sparrow requires

- `SPARROW_CONFIG`: The path to the sparrow.yml.
- `SPARROW_SLACK_WEBHOOK`: Slack webhook URL.
- `GITHUB_TOKEN`: GitHub personal access token with "repo" scope.

To authenticate as a GitHub App instead of a personal access token, set

- `GITHUB_APP_ID`: The ID of the GitHub App.
- `GITHUB_APP_PRIVATE_KEY`: The private key of the GitHub App in PEM format.

The GitHub App needs "Contents: Read and write" and "Pull requests: Read and
write" permissions, and must be installed on both the config repositories and
the source repositories. Sparrow reads the commit message of the source
repository to fill in the pull request. The config repository and its source
repositories must have the same owner, because Sparrow calls the API with the
token of a single installation. `GITHUB_TOKEN` is ignored when both variables
are set.

With `bypass_pull_request`, Sparrow pushes to master as the GitHub App. If
master is protected by branch protection or rulesets, add the GitHub App to
the bypass list.

The IAM key must have

- roles/pubsub.subscriber
- roles/pubsub.viewer

### Failed Jobs

A failed job is logged and reported to Sentry (`SENTRY_DSN`). If the failure
may succeed later (connection errors, timeouts, 5xx responses, GitHub rate
limits), the message is nacked and Cloud PubSub redelivers it. Any other
failure acknowledges the message so a bug or a malformed event does not loop
forever. Configure a retry policy with exponential backoff and a dead-letter
topic on each subscription to bound the redeliveries.

## Development

TBA.
