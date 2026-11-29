# Blog commands

Mount `ttrek-web-blog` with accounts. Use `default` for an unnamed mount or the declared instance ID for a named mount. Content paths start at `/` inside that instance.

## blog recent instance ?limit?

Returns newest posts first as dictionaries with `path`, `title`, and `published_at`. The default limit is 10 and the maximum is 50.

## blog get instance path

Returns the active item’s `path`, `parent_path`, `item_type`, `title`, `markdown`, `revision` and `updated_at`. Unknown instances and missing content raise 404.

## blog create instance parent fields

Creates a page under an existing folder and returns its local browser URL. Enable creation on the mount and supply `title`, `markdown`, and the submitted `csrf` token. Blog creation also requires a YYYY-MM-DD publication date in `published_at`. The editor’s attachment fields are available when a files library is configured.

## blog edit instance path fields

Updates the page and returns its local browser URL. Supply `title`, `markdown`, `csrf`, and the displayed `revision`. A stale edit raises 409. Both writes require a writable signed-in POST and use the mounted editor’s authorization and CSRF callbacks.

```tcl
set item [blog get default $path]
set title [dict get $item title]
```
