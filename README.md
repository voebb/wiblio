# ZLB Community Plugin

| Discourse version | Status                                                                                                                                                                                        |
| ----------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `release`         | [![Daily build](https://github.com/voebb/zlb-community/actions/workflows/daily-build.yml/badge.svg)](https://github.com/voebb/zlb-community/actions/workflows/daily-build.yml)                 |
| `latest`          | [![Weekly build](https://github.com/voebb/zlb-community/actions/workflows/weekly-build.yml/badge.svg)](https://github.com/voebb/zlb-community/actions/workflows/weekly-build.yml)              |

This plugin enables community group features for Discourse. It also adds an age checkbox to the invitation redemption form to confirm an age of 18+ years.

## Development

The plugin requires the Discourse app around it for local development.

### Setup

1. [Set up Discourse for local development](https://meta.discourse.org/t/set-up-a-local-discourse-development-environment/182882)
2. Clone this repo into the `discourse/plugins/` folder
3. Migrate the database including migrations from plugins: `LOAD_PLUGINS=1 bin/rails db:migrate`
4. Make sure the plugin is enabled in `admin/plugins`

### Tests

From the root of the `discourse` repo, run:

- `bin/rspec [<plugins/zlb-community/path-to-spec-files>]` to run Ruby tests
- `bin/qunit [<path-to-tests>]` to run JavaScript tests

Visit http://localhost:4200/tests to run JavaScript acceptance tests in the browser.

#### System tests

To run system tests in a headfull browser for debugging, set `PLAYWRIGHT_HEADLESS=0`.

### Linting & Formatting

From the root of the `discourse` repo, run:

- `bin/lint plugins/zlb-community` for linting
- `bin/lint --fix plugins/zlb-community` for formatting

### Styleguide

Enable the plugin in Discourse's admin UI: "Styleguide enabled".
Then the styleguide is available at http://localhost:4200/styleguide for admin users.

## Deployment

The plugin is deployed to all ZLB Wiblio environments:

| Environment | URL                         | Management | Deploy method  |
| ----------- | --------------------------- | ---------- | -------------- |
| dev         | https://dev.wiblio.org/     | VM         | manual rebuild |
| staging     | https://staging.wiblio.org/ | kubernetes | automatic      |
| production  | https://wiblio.org/         | kubernetes | manual trigger |

To deploy changes:

1. **Checkout the `<Environment>` branch locally (e.g. `staging`) and set it to the latest changes of its base stage branch (e.g. `main`)**

   This is our convention for deployment stages:

   | Environment | Branch     | Base    |
   | ----------- | ---------- | ------- |
   | dev         | dev        | main    |
   | staging     | staging    | main    |
   | production  | production | staging |

   ```bash
   git checkout staging && git fetch && git reset --hard origin/main
   ```

   For `production`, this would be:

   ```bash
   git checkout production && git fetch && git reset --hard origin/staging
   ```

2. **Trigger the deployment pipeline**

   Push the respective updated branch:

   ```bash
   git push <Environment>
   ```

   For `kubernetes` managed environments, that's all you need to do. [Renovate bot](https://docs.renovatebot.com/) will pick up the changes and deploy in environment within the next 30 minutes. The `staging` environment will auto-deploy with the change. For `production`, you need manual action from somebody at infra.run.

   For `VM` managed environments (`dev`), the build needs to be triggered manually:
   1. Connect to the server: `ssh user@dev.wiblio.org`
   2. Elevate user permissions on the server: `sudo su`
   3. Rebuild the Discourse container: `/var/discourse/launcher rebuild app`

   Rebuilding will update Discourse itself and all installed plugins to the latest versions and restart the app.

### Add Deployment

To add the plugin to a Discourse instance from ZLB managed by infra.run, follow the guide in the [wiki](https://zlb.openproject.eu/projects/d30-umsetzung-hosting-betrieb-and-entwicklung/wiki/deployments#op-frag-deployment).

To add the plugin to another Discourse instance follow the guide to [install plugins on a self-hosted site](https://meta.discourse.org/t/install-plugins-on-a-self-hosted-site/19157). Use a GitHub personal access token with read access to the repository for the Git URL and point it to a branch matching the environment:

```yml
hooks:
  after_code:
    - exec:
        cd: "$home/plugins"
        cmd:
          - git clone -b <branch-name> https://<token>@github.com/voebb/zlb-community.git
```
