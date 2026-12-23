# Mediahub Bridge

One-file WordPress plugin. Copy the `mediahub-bridge` folder into `wp-content/plugins/` on
each of the four sites and activate it. It adds nothing to the database and no admin screen.

Everything else the app needs is already in WordPress core's REST API. The plugin only adds a
`mediahub` field to posts so a feed card (image, author, category and tag names) needs one
request instead of three, and a `mediahub_sort=views` parameter for the most viewed posts.

## Requests the app makes (per site)

Feed page (20 items, newest first, card-ready):
```
/wp-json/wp/v2/posts?per_page=20&page=1&_fields=id,date,link,title,excerpt,categories,tags,mediahub
```
Feed for followed topics: add `&categories=3,7` and/or `&tags=12,40`.

Most viewed posts since a moment (bridge 0.2.0 or later):
```
/wp-json/wp/v2/posts?mediahub_sort=views&after=2026-12-16T08:00:00.000Z&per_page=20&offset=0&_fields=id,date_gmt,link,title,excerpt,categories,tags,mediahub,views
```
The counts come from the WP-PostViews plugin, active on all four sites, which also adds the
`views` field. Without `after` the sort is ignored. Reading in the app does not add a view.

Search: add `&search=words`.

Popular categories and tags (by post count):
```
/wp-json/wp/v2/categories?orderby=count&order=desc&per_page=30&_fields=id,name,slug,count
/wp-json/wp/v2/tags?orderby=count&order=desc&per_page=50&_fields=id,name,slug,count
```

Article body:
```
/wp-json/wp/v2/posts/{id}?_fields=id,date,link,title,content,mediahub
```

`mediahub` looks like:
```json
{
  "image": { "url": "https://site/wp-content/uploads/2026/11/x-768x432.jpg", "width": 768, "height": 432 },
  "author_name": "Jane Doe",
  "categories": [ { "id": 3, "name": "Politics", "slug": "politics" } ],
  "tags": [ { "id": 12, "name": "Elections", "slug": "elections" } ]
}
```
`image` is `null` when the post has no featured image. The size is `medium_large` (768 px wide)
when it exists; otherwise WordPress returns the closest size it has.

## Check a site before building the app
Open `https://SITE/wp-json/wp/v2/posts?per_page=1&_fields=id,mediahub` in a browser. A JSON
array with a `mediahub` object means the plugin is active and the REST API is reachable.
