# How Grassy derives golf course geometry from OpenStreetMap

Under section 4.6(b) of the Open Database License 1.0 (ODbL), this document describes how Grassy builds the OpenStreetMap-derived golf course geometry served by the GolfKit API. It sets out the method of the alterations to the OpenStreetMap database, and it comes with a file of the manual alterations ([`grassy-osm-alterations.geojson`](grassy-osm-alterations.geojson)). Both are free to download here, and this folder is the copy Grassy keeps up to date.

- **Source:** OpenStreetMap. © OpenStreetMap contributors. Available under the ODbL 1.0: https://www.openstreetmap.org/copyright
- **Snapshot:** Geofabrik regional extracts (https://download.geofabrik.de/) of the OpenStreetMap planet, downloaded when each course was built, between July and October 2026. Standing water (step 5) was added from OpenStreetMap data taken in October to December 2026. Anyone can reproduce the OpenStreetMap state on those dates from the full-history planet file (https://planet.openstreetmap.org/).
- **License of the result:** ODbL 1.0, with the attribution "© OpenStreetMap contributors".

## 1. Extraction

From each regional `.osm.pbf` file, keep the nodes, ways and relations tagged as follows:

```sh
osmium tags-filter region-latest.osm.pbf \
  nwr/golf=hole,green,fairway,bunker,tee,rough,water_hazard,lateral_water_hazard,cartpath,path,driving_range,practice,clubhouse \
  nwr/leisure=golf_course,practice_pitch \
  -o golf.osm.pbf
```

- Ways are resolved to coordinates. `golf=hole`, `cartpath` and `path` are kept as lines, and the other tags as polygons.
- Multipolygon relations (including `leisure=golf_course` relations) are stitched into polygons from their outer member ways.
- The tags `ref`, `par` and `name` on `golf=hole` are kept as they appear in OpenStreetMap.

## 2. Grouping into courses

- **Outside the US:** each `leisure=golf_course` area is one course. The holes, greens and other features inside it belong to that course. If two footprints overlap by more than 70% of the smaller one, they are treated as the same course and only the larger one is kept.
- **In the US:** holes and greens are grouped by distance. Everything within 1,300 m of a course's location belongs to that course. The other features are those whose center lies inside an area around the course's holes (the convex hull of the hole lines and green points, widened by about 45 m).
- Each course is linked to Grassy's own course list by location and name. That link is an identifier only. Grassy's course list (names, scorecards, ratings and other details) is a separate database and not part of the OpenStreetMap-derived database.

## 3. Holes and derived values

For each `golf=hole` line with a numeric `ref`:

- **Hole number:** the hole's `ref` tag. If several lines share a number, the one whose length is closest to the course's published yardage for that hole is kept.
- **Direction:** the line runs from tee to green. If it starts nearer a green than it ends, it is reversed.
- **Green:** the `golf=green` polygon nearest the end of the line, if it lies within 80 m. Otherwise the hole has no green.
- **Front, center and back of the green:** the last segment of the line gives the direction of play. Front and back are the points of the green's outline that lie furthest back and furthest forward along that direction. Center is the green polygon's centroid. Green depth is the distance from front to back.
- **Measured length:** the length of the line, in yards.
- **Dogleg:** wherever the line bends by more than 6°, the bend is counted. If the bends add up to more than 15°, the hole is a dogleg left or right. The point of the sharpest bend gives the distance to the corner.
- **Hazards and other features:** each feature belongs to the hole whose line lies nearest.

**Checks:** where a course has a published scorecard, a hole's measured length must be within 25 yards of its card yardage. Where it has none, the length must fit the hole's OpenStreetMap `par` (par 3: 60–290 yards, par 4: 230–530, par 5: 430–760, par 6: 560–900). Courses that fail these checks are held back for human review and may not be published.

## 4. Manual alterations

A small number of holes were corrected by hand after review (tee, fairway or green points and the hole line), on 3 courses as of December 11, 2026. Each correction is in `grassy-osm-alterations.geojson` (GeoJSON, WGS 84), keyed by course and hole number.

## 5. Standing water

Courses may also get standing water from OpenStreetMap that the golf tags miss:

- **Tags:** `natural=water`, any `water=*` except `river`, `canal`, `stream`, `ditch`, `drain` and `wastewater`, `landuse=reservoir`, and `landuse=basin` + `basin=retention`.
- **Clipping:** each water body is cut to the course footprint. A piece is kept only if it is at least 100 m². If the water body crosses the course boundary (less than 95% inside), the inside piece must also still exist after shrinking it inward by 6 m.
- **Overlaps:** a piece already at least 50% covered by golf-tagged water is skipped, and any part lying under a green, tee or bunker is removed.

## What is not included

Grassy's own data is not part of the OpenStreetMap-derived database and is not covered by this document. That includes course details, scorecards, Course Rating and Slope, elevation, green surveys and geometry from non-OpenStreetMap sources.
