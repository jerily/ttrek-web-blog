# ttrek-web-blog — User & Technical Requirements

## Rules
- Implement the package in Tcl and use `tpersist`, `cmark_gfm` and the shared Lexical editor in `ttrek-web-components`.
- Provide `::ttrek::web::blog::mount` in `library/mount.tcl`, following the [web package mount contract](MOUNTING.md).
- Schema setup and directory import remain explicit maintenance work.

## Commandments
- Own `web_blog_items` and `web_blog_revisions`; scope every query by domain.
- Install independently of ttrek-web-wiki. Do not add a shared content package or compatibility layer.
- Preserve revisions and deactivate removed sources.
- Keep blog persistence, routing and templates inside this package.
- Render the blog index, posts and editor with its own `jinja2-tcl` templates.

## Principles
- The host owns its router, connection, authentication and CSRF callbacks.
- A blog is a chronological publication of dated Markdown files.

## Best Practices
- Open a dedicated `tpersist` connection with `-autobegin 0` in each worker.
- Mount before catch-all routes; use a distinct prefix for each mount.

## Generic Guidelines
- `library/mount.tcl` is the standardized entry-point location for all web packages.
- `::ttrek::web::blog` owns its schema, persistence, routes, templates and publication-date rules.
- SQLite is the supported backend for this first release.

## Install and use

`ttrek.json` directly declares Tcl, `tpersist`, `tpathexp`, `cmark-gfm-tcl`, `jinja2-tcl`, `tjson`, and `tdbcsqlite3`. The public registry supplies these dependencies. No wiki installation is required.

Install from the private ttrek registry:

```sh
ttrek install -y ttrek-web-blog@4.1.2
```

Requires the native dependencies listed above, matching the Tcl interpreter ABI. No native code or JavaScript build is needed:

```sh
cmake -S . -B build -DTCLSH=tclsh9.1
cmake --install build --prefix "$PWD/stage"
```

Installation creates `stage/lib/ttrek-web-blog4.1.2`. Put that directory (or `stage/lib`) and dependency packages on the Tcl search path.

```tcl
package require ttrek-web-blog
set db [::tpersist::db_connect -database company.sqlite -autobegin 0]
::ttrek::web::blog::initdb $db
set blog [::ttrek::web::blog::create -connection $db -domain example.com -title Journal]
::ttrek::web::blog::sync $blog
set router [::tpathexp::router]
::ttrek::web::blog::mount $router [dict create prefix /blog options [dict create -store $blog]]
puts [dict get [$router dispatch {method GET path /blog}] body]
```

`sync store ?directory?` imports Markdown recursively from `content/` in the working directory by default. Pass `content/blog` to select that subtree. Use filenames such as `2026-11-05-launch.md` containing `# Launch`. The resulting path is `/2026-11-05-launch`, beneath the configured mount prefix. Nested source directories retain their slug hierarchy; the main blog index lists all active posts newest first, regardless of folder. Dates must be real calendar dates in `YYYY-MM-DD` form. A malformed filename aborts the import. Dates order posts; they do not schedule future publication. All successfully imported posts are public immediately.

The title comes from the first Markdown heading or filename stem after removing its date prefix. New imports use the full filename stem, including the date, for the URL. Changing the heading or editing the title in the browser keeps that URL stable. Imports from earlier versions retain their published paths when the same source file is synchronized again. A source change supersedes browser edits and retains them in history; unchanged sources preserve browser edits.

The saved title supplies the visible post heading. Rendering omits a leading Markdown H1 to avoid a duplicate title; stored Markdown remains unchanged.

Public commands are `create`, `initdb`, `sync`, `load`, `posts`, `history`, `add`, `save` and `mount`. `posts store` returns active post dictionaries ordered by `published_at DESC, path ASC`. `save` requires the expected revision. `add store /parent title markdown YYYY-MM-DD` creates a post at a date-and-title-derived URL with revision 1. The date must be a real calendar date; it orders posts without scheduling publication.

Mount options, authorization/CSRF callbacks and `/_assets`/`/_edit` route conventions are documented in [MOUNTING.md](MOUNTING.md). Use **Insert table** to edit GFM tables. **Insert image** lets you choose a thumbnail from the post or your library, or upload an image. Click an image to edit its alt text. The post lists all attached files by name under **Attachments**. Unsupported Markdown opens in source mode.

In the mount context’s `options`, use `-config [dict create master_template $trustedTemplateSource]` to
replace the package page layout for that instance. The optional `templates` config
key supplies additional named template sources. See the mount contract for the
layout blocks and context. `library/initdb.tcl` supplies the public `initdb`
entry point; hosts invoke it explicitly before importing blog content.

## Browser creation

Enable browser creation with `-config {blog_allow_create true}` on the mount, alongside
both editor callbacks. The flag defaults to `false` and must be a boolean. It does
not enable editing by itself. The index and item pages show **New post** in edit
mode; the form uses the existing local Markdown editor. Creation is authorized,
CSRF checked and stored atomically with revision 1. Existing URLs, including
inactive items, return 409 instead of being overwritten.

Browser-created items have an empty `source_path` and are stored only in SQLite.
Sync preserves these items and their parent folders, even when a source folder
is removed. A source file colliding with a browser-created URL aborts sync with
409; it cannot silently replace that item. Source-backed items retain their
existing import/update/deactivation behavior.

## Schema and editor ownership

Tables are `web_blog_items` and `web_blog_revisions`, keyed by domain, path and
revision. Publication dates belong to the blog item schema. `initdb` creates only
these tables. Version remains `0.1.0`; there are no legacy-table reads, migrations
or compatibility wrappers. Initialize the new schema explicitly and import the
desired sources; old browser revisions are not copied automatically.

Rich writing forms request the `markdown-editor` bundle from `ttrek-web-components`. That package owns the editor source, styles, npm lockfile and third-party licenses. Blog installations use its prebuilt assets.

## Verification

Run `tclsh9.1 tests/all.tcl` with dependency packages discoverable. Tests cover date validation, ordering, domain isolation, import history and mounted routes. The package tests cover editor authorization, CSRF, revisions, templates and assets without loading wiki.

## Security
### Surface
Public blog index, folder and post views, local editor assets, and optional editing routes.

### Protections
The blog implementation binds SQL values, scopes every query, escapes metadata, uses safe cmark rendering, rejects invalid paths, checks authorization and CSRF, and prevents stale browser updates. Editing is disabled by default; creation additionally requires `blog_allow_create true`.

### Pending
The host owns production authentication, TLS, transport limits and rate limiting. RSS, tags, author profiles, drafts, scheduling and pagination are outside this initial package.

## Database indexes

Post reads and revision history use their composite primary keys. Folder reads use `web_blog_children (domain, parent_path, active)`. The dated post list uses `(domain, active, item_type, published_at DESC, path)` through tpersist 0.1.3.

All database operations use `tpersist`. Rerun the explicit `initdb` maintenance
operation to add these indexes to existing databases. Index creation is
idempotent and never runs in request handlers.

## Browser assets

The `cdn.files` list in [app.json](app.json) registers the browser files under `assets/`. The host supplies the package URLs in `ttrek_cdn`. Standalone templates retain the original local routes. Register new imports and stylesheets with their sibling files and release a new package version when the bytes change.
