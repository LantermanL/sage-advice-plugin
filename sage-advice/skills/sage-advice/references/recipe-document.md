# Recipe document reference (schemaVersion 1)

Source of truth: the app's schema and `validate_recipe`. This is a working summary. For a complete example, call `get_recipe` on any existing recipe. Unknown fields are refused.

## Top level (all required)

| Field | Type and limits |
|---|---|
| `schemaVersion` | the number `1` |
| `title` | string, 1-160 |
| `summary` | string, up to 1000 (may be empty) |
| `category` | string, 1-80 (for example "Breakfast") |
| `tags` | array of strings (1-60 each), up to 40 |
| `equipment` | array of strings (1-200 each), up to 60 |
| `yield` | `{ count, unit, servings, qualifier }`: `count` and `servings` are decimal strings, `unit` 1-60 chars ("pancakes"), `qualifier` string (may be empty) |
| `timing` | `{ prepMinutes?, cookMinutes?, totalMinutes?, note? }`: whole numbers of minutes, `note` up to 500 |
| `scaling` | `{ mode, minMultiplier, maxMultiplier, note }`: `mode` is `linear`, `batch_only` or `disabled`; multipliers are decimal strings; `note` may be empty |
| `sections` | 1-40 of `{ id, title, ingredientIds[], stepIds[] }` |
| `ingredients` | up to 200 (below) |
| `steps` | 1-200 (below) |
| `variants` | 1-20 of `{ id, label, sectionIds[] (at least 1), ingredientIds[], stepIds[] (at least 1), note }` |
| `defaultVariantId` | id of one of the variants |
| `verification` | `{ status, components[], note }` (below) |
| `source` | `{ kind, externalKey, references[], localSourcePath?, importedAt? }` |
| `help` | array of `{ title, body }` (body up to 2000), up to 40; may be empty |
| `attachmentIds` | array of picture UUIDs from `upload_image`, up to 20; the FIRST is the cover photo; `[]` for none |

A simple recipe has one section (for example id `main`), one variant (id `default`) that lists every section, ingredient and step id, and `defaultVariantId: "default"`.

## Ids

Section, ingredient, step, timer, variant and component ids match `^[A-Za-z0-9][A-Za-z0-9._-]*$` (up to 64 chars) and must be unique within their kind. Reference things by id everywhere; do not repeat names.

## Ingredients

`{ id, catalogKey, name, amount, unit, preparation, optional, shopping, category, scalePolicy, alternates?, note? }` (all but the last two are required)
- `catalogKey`: lowercase words joined by `.` or `-` (for example `eggs.chicken.large`, `flour.all-purpose`).
- `amount`: `{ "min": "3", "max": null }` (`max` null, or a decimal string for a range), or `null` for "to taste". Amounts are positive decimal strings matching `^\d+(\.\d+)?$`.
- `unit`: required when there is an amount; must be `null` when there is none. Known units: `g`, `kg`, `ml`, `l`, `tsp_us`, `tbsp_us`, `cup_us`, and the counts `count`, `clove`, `sprig`, `slice`, `can`, `stick`, `leaf`, `piece`, `head`, `bunch`, `packet`, `sheet`. Other units give a warning and are never converted.
- No amount means `note` is required ("to taste", "as needed").
- `preparation`: string, may be empty ("separated", "chopped").
- `scalePolicy`: `linear`, `fixed` or `manual`. `category`: shopping aisle string.
- `alternates`: up to 8 of `{ display, approximate }`, for example the same amount in another unit.
- Every ingredient id appears in a section's `ingredientIds` and in the variants that use it.

## Steps

`{ id, title, body, ingredientIds, timers, criticalChecks, optional, scaleNote? }`
- `body`: 1-6000 chars, plain text, no HTML. May contain `{{amount:<ingredientId>}}` (renders that ingredient's scaled amount) and `{{yield_count}}`. Every `{{amount:id}}` must name an existing ingredient AND that id must be in this step's `ingredientIds`.
- `ingredientIds`: the ingredients this step uses (may be empty).
- `timers`: up to 12 of `{ id, label, seconds, rangeMaxSeconds?, instruction }` (`rangeMaxSeconds` must exceed `seconds`).
- `criticalChecks`: up to 12 short strings ("Meringue holds a stiff peak").
- Every step id appears in a section's `stepIds` and in the variants that use it.

## Verification

`status` is `untested`, `partly_tested` or `tested`; components are `{ id, label, status, evidenceNoteId? }`. A new recipe uses `{ "status": "untested", "components": [{ "id": "whole-recipe", "label": "<what it is>", "status": "untested" }], "note": "" }`. You cannot raise any status (`evidence_elevation_refused`); keep it as the current revision has it. Never describe a recipe as tested.

## Source

`kind`: `original` (the person's own), `adapted` or `imported`. `externalKey`: your stable key, letters, digits and `: / . _ -`, starting with a letter or digit, up to 200 chars, equal to the `externalKey` you pass to `create_recipe`. `references`: `{ label, url }` with an http(s) url, up to 20; credit sources you adapted from.

## Validation codes you may see

Errors: `duplicate_id`, `unknown_ingredient`, `unknown_section`, `unknown_step`, `unknown_variant`, `variant_unresolved`, `ingredient_not_in_section`, `step_not_in_section`, `unknown_token`, `unknown_token_reference`, `token_not_in_step`, `unit_required`, `unit_without_amount`, `amount_not_positive`, `amount_note_required`, `range_inverted`, `timer_range_inverted`, `html_not_allowed`, `yield_not_positive`, `multiplier_not_positive`, `multiplier_range_inverted`, `batch_multiplier_not_whole`, `disabled_multiplier`, `verification_overstated`, `verification_understated`.
Warnings (fix them when you can): `literal_amount_in_linear_recipe` (a literal amount in step text will not scale: use an amount link), `unknown_unit`.

## Tool arguments at a glance

- `search_recipes`: query, externalKey, includeArchived, limit (1-50)
- `get_recipe`: recipeId, revisionId
- `recipe_history`: recipeId
- `validate_recipe`: document
- `diff_recipe`: recipeId, document, againstRevisionId
- `create_recipe`: document, externalKey, changeSummary (1-500), publish
- `revise_recipe`: recipeId, baseRevisionId, document, changeSummary, publish
- `publish_revision`: recipeId, revisionId
- `add_note`: recipeId, body, kind (`kitchen_feedback`, `tip`, `change_request`, `general`), evidenceType (`none`, `user_reported`, `cooked_by_author` which is refused), revisionId, componentIds
- `upload_image`: exactly one of imageUrl, imagePath, imageBase64; filename
- `set_recipe_photo`: recipeId, baseRevisionId, attachmentId (or null), publish
- `sync_now`: waitSeconds (1-60)

Ids are UUIDs exactly as the tools return them. Permissions: read for the search and read tools, write for create, revise, notes and pictures, publish for publishing; `sync_now` needs none.
