# ZLB Community Plugin

This plugin enables community group features for Discourse.

- Add an age checkbox to the registration form for confirming 18+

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

The plugin is installed in ZLB's `dev` environment https://dev.wiblio.org/.

To deploy the latest changes:

1. Checkout the `dev` branch locally add the latest changes:

```bash
git checkout dev && git fetch && git reset --hard origin/main
```

2. Connect to the server:

```bash
ssh user@dev.wiblio.org
```

3. Elevate user permissions on the server:

```bash
sudo su
```

4. Rebuild the Discourse container:

```bash
/var/discourse/launcher rebuild app
```

Rebuilding will update Discourse itself and all installed plugins to the latest versions and restart the app.

### Add Deployment

To add the plugin to another Discourse instance from ZLB follow the guide to [install plugins on a self-hosted site](https://meta.discourse.org/t/install-plugins-on-a-self-hosted-site/19157). Use a GH personal access token with read access to the repository for the Git URL and point it to a branch matching the environment:

```yml
hooks:
  after_code:
    - exec:
        cd: "$home/plugins"
        cmd:
          - git clone -b <branch-name> https://<token>@github.com/bitcrowd/zlb-community.git
```
