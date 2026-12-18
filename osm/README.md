# How Grassy derives golf course geometry from OpenStreetMap

Under section 4.6(b) of the Open Database License 1.0 (ODbL), this document describes how Grassy builds the OpenStreetMap-derived golf course geometry served by the GolfKit API. It sets out the method of the alterations to the OpenStreetMap database, and it comes with a file of the manual alterations ([`grassy-osm-alterations.geojson`](grassy-osm-alterations.geojson)). Both are free to download here, and this folder is the copy Grassy keeps up to date.

- **Source:** OpenStreetMap. © OpenStreetMap contributors. Available under the ODbL 1.0: https://www.openstreetmap.org/copyright
- **Snapshot:** OpenStreetMap data as it stood when each course was built, between July and October 2026. It was read from Geofabrik regional extracts (https://download.geofabrik.de/) and, for some US courses, from the Overpass API. Standing water (step 6) was added in October to December 2026, from a US water extract and, elsewhere, from the Overpass API. Anyone can reproduce the OpenStreetMap state on those dates from the full-history planet file (https://planet.openstreetmap.org/). A course can also be refreshed later from current OpenStreetMap, hole by hole (step 8).
- **License of the result:** ODbL 1.0, with the attribution "© OpenStreetMap contributors".

## 1. Extraction

From each regional `.osm.pbf` file, select the golf objects. This command selects a little more than the pipeline uses (the pipeline ignores tagged nodes, and reads relations only for `leisure=golf_course` and the polygon golf tags):

```sh
osmium tags-filter region-latest.osm.pbf \
  nwr/golf=hole,green,fairway,bunker,tee,rough,water_hazard,lateral_water_hazard,cartpath,path,driving_range,practice,clubhouse \
  nwr/leisure=golf_course,practice_pitch \
  -o golf.osm.pbf
```

- Ways are resolved to coordinates. `golf=hole`, `cartpath` and `path` are kept as lines, and the other tags as polygons.
- Multipolygon relations are stitched into polygons from their **outer** member ways only. Inner rings are dropped, so a fairway with a bunker cut out of it is served as a solid fairway (the bunker is served separately).
- `golf=water_hazard` is served as `water_hazard_yellow`, and `golf=lateral_water_hazard` as `water_hazard_red`.
- The tags `ref`, `par` and `name` on `golf=hole` are kept as they appear in OpenStreetMap.

## 2. Simplification

Feature polygons and lines (not hole lines) are simplified with the Douglas–Peucker algorithm, with a tolerance of 0.000012° (about 1.3 m), keeping topology. Coordinates are rounded to 7 decimal places.

## 3. Grouping into courses

- **Outside the US:** each `leisure=golf_course` area is one course. The holes, greens and other features inside it belong to that course. A course needs at least 3 holes. Where footprints overlap by more than 70% of the smaller one, they are treated as the same course and the one with more holes is kept. A footprint whose center is within 400 m of a course Grassy already maps from other sources is skipped.
- **In the US, from the Overpass API:** the `leisure=golf_course` areas within 2,500 m of the course's location are fetched, and each hole goes to the area that contains its midpoint (else the nearest area). Of those groups, the one whose hole lengths best match the course's published yardages, and that covers at least 70% of its holes (counting at most 9), is kept. Failing that, the largest group is kept.
- **In the US, from Geofabrik extracts:** holes and greens are grouped by distance. Everything within 1,300 m of a course's location belongs to that course. The other features are those whose center lies inside an area around the course's holes (the convex hull of the hole lines and green points, widened by about 45 m).
- Each course is linked to Grassy's own course list by location and name. That link is an identifier only. Grassy's course list (names, scorecards, ratings and other details) is a separate database and not part of the OpenStreetMap-derived database.

## 4. Holes and derived values

For each `golf=hole` line with a numeric `ref`:

- **Hole number:** the hole's `ref` tag. If several lines share a number, the one whose length is closest to the course's published yardage for that hole is kept.
- **Direction:** the line runs from tee to green. If it starts nearer a green than it ends, it is reversed.
- **Green:** the `golf=green` polygon nearest the end of the line, if it lies within 80 m. A hole with no green is not published.
- **Front, center and back of the green:** the last segment of the line gives the direction of play. Front and back are the points of the green's outline that lie furthest back and furthest forward along that direction. Center is the green polygon's centroid. Green depth is the distance from front to back.
- **Measured length:** the length of the line, in yards.
- **Dogleg:** wherever the line bends by more than 6°, the bend is counted. If the bends add up to more than 15°, the hole is a dogleg left or right. The point of the sharpest bend gives the distance to the corner.

**Checks:**

- **With a published scorecard,** a hole's measured length must lie between the shortest card yardage for that hole minus 25 yards and the longest plus 25 yards, across all tee sets.
- **Without one,** at least 90% of the holes must have an OpenStreetMap `par`, and at least 80% of those must have a length that fits their par: par 3, 60–290 yards; par 4, 230–530; par 5, 430–760; par 6, 560–900. A hole whose length doesn't fit its par gets no yardage.
- **Courses that fail** are not published automatically.

## 5. Features per hole

When the API serves features for one hole, each feature belongs to the hole whose line is nearest, if that line is within 45 m. If a second hole's line is also within 45 m and nearly as close (within 1.5 times the distance, or 10 m), the feature goes to whichever of the two holes' greens it borders (within 10 m of the green's outline).

## 6. Standing water

Courses may also get standing water from OpenStreetMap that the golf tags miss:

- **Tags:** `natural=water`, any `water=*` except `wastewater`, `landuse=reservoir`, and `landuse=basin` + `basin=retention`. Only closed areas count. Multipolygons are assembled from all their member ways, with inner rings kept as islands.
- **Clipping:** each water body is cut to the course footprint. A piece is kept only if it is at least 100 m². If the water body crosses the course boundary (less than 95% inside), the inside piece must also still exist after shrinking it inward by 6 m.
- **Overlaps:** a piece at least 50% covered by golf-tagged water, or by water already added, is skipped. Any part lying under a green, tee or bunker, or on an island of a golf water hazard, is removed, and so is any overlap with water already there.
- **Clean-up:** where something was cut away (a green, tee, bunker, island or existing water), the piece is opened by 6 m, which removes leftover strips narrower than about 12 m next to the cut. Other narrow water is kept. Each piece is then split around any islands, so every published piece is a simple polygon.

## 7. Manual alterations

A small number of holes were corrected by hand (including corrections still under review), on 3 courses as of December 11, 2026. Each correction is in `grassy-osm-alterations.geojson` (GeoJSON, WGS 84), keyed by course and hole number. Corrections are applied in this order:

1. If a course has a `hole_order` entry, its holes are renumbered first.
2. For each corrected hole, the correction replaces the tee (the first point of the corrected line), the hole line, the green center, the front and back points, and the green depth.
3. The hole's par and yardage are kept (after a renumbering, they move with the hole), and its dogleg is cleared. A correction for a hole missing from the OpenStreetMap data adds it as a new hole, with no par or yardage.

## 8. Refreshing a course from current OpenStreetMap

There is no automatic refresh schedule. Since December 18, 2026, a GolfKit developer can ask for one course to be refreshed with the `request_course_refresh` tool (for example after fixing a hole in OpenStreetMap), and `get_course_refresh` reports the result:

1. The course's area is read from the Overpass API as it is at that moment: `golf=hole` and `golf=green` ways and relations, and `leisure=golf_course` areas. An answer whose data is more than 24 hours old is not used.
2. A hole belongs to the course when the midpoint of its line lies inside the `leisure=golf_course` area that holds most of the course's current greens. If no such area is mapped, the midpoint must be within 400 m of the course's current holes.
3. Each hole is derived as in steps 2 and 4: the line's direction, the green within 80 m of its end, the front, center and back, the measured length, and the same scorecard or par check. The line is kept as mapped, with at most 24 points. The green's center is its centroid.
4. A hole whose tee and green are each within 9 m of what Grassy already serves is left as it is. Every other hole that passes the checks is reviewed against satellite imagery (Claude). A hole that passes the review is served from then on as a correction to the course, with the same OpenStreetMap attribution. Its par stays, and a measured yardage is measured again along the new line.

Refreshed holes are served the same way as the manual corrections in step 7, so they are also listed in `grassy-osm-alterations.geojson` from its next monthly update.

## What is not included

Grassy's own data is not part of the OpenStreetMap-derived database and is not covered by this document. That includes course details, scorecards, Course Rating and Slope, elevation, green surveys and geometry from non-OpenStreetMap sources.
