# Quick actions

The quick actions that ship with voxxloop. The app bundles this folder: the actions
listed under `initial` in `index.json` are active after installation, the ones under
`library` can be added in Settings > Quick Actions.

Each action is one file per language, `en/<id>.json` and `de/<id>.json`, in the format
the app exports (Settings > Quick Actions > … > Export…). The two files of an action
differ in `name` and `instruction` only. A file holds settings and text, nothing that
could run. `app/SPEC.md`, section 13, describes the fields.

To contribute an action, export it from the app, add it in both languages, list its id
in `index.json` and open a pull request.
