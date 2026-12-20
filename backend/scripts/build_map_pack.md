# Building free offline map packs (PMTiles)

1. Download the free Pakistan extract: https://download.geofabrik.de/asia/pakistan-latest.osm.pbf
2. Install Planetiler (free, Java): https://github.com/onthegomap/planetiler
3. Build vector tiles for one region (example: Hunza-Nagar bounding box):
   ```bash
   java -jar planetiler.jar --osm-path=pakistan-latest.osm.pbf \
     --bounds=74.2,36.0,75.6,37.1 --output=hunza-nagar.pmtiles
   ```
4. Host the .pmtiles file for free (GitHub Releases, your own server's /uploads folder, or Cloudflare R2 free tier).
5. Set `pack_url` and `pack_size_mb` on the region in the admin API (`PATCH /api/admin/regions/{id}`) and bump `pack_version`.
   The app downloads the pack and redraws the map offline.

Do NOT bulk-download tiles from tile.openstreetmap.org; its usage policy forbids it.
