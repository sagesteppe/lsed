# Patch and subpatch delineation for survey-unit mapping

1.  [`delineate_patches`](https://sagesteppe.github.io/lsed/reference/delineate_patches.md)
    binarises the probability surface at a suitability threshold. It
    then runs a marker-controlled watershed (via WhiteboxTools) to break
    the suitable network at low necks. A rook's-case component fallback
    covers cells that drain off-mask. Slivers below `min_area` are then
    dropped. This is the shared front end for both subdivision levers.

2.  [`band_subpatches`](https://sagesteppe.github.io/lsed/reference/band_subpatches.md)
    subdivides each oversized patch. It *contours* the raw surface into
    fixed suitability bands and finds same-band connected pieces (igraph
    components). It then *snaps* sub-threshold pieces into their
    highest-band contiguous neighbour
    ([`snap_pieces`](https://sagesteppe.github.io/lsed/reference/snap_pieces.md)).
    Finally it geometrically caps any surviving unit still above the
    maximum size
    ([`kcap`](https://sagesteppe.github.io/lsed/reference/kcap.md)).

## Usage

``` r
m2_per_acre
```

## Details

terra and whitebox do the raster and watershed work. igraph handles the
connected-component and region-adjacency graphs, and
[`rook_edges`](https://sagesteppe.github.io/lsed/reference/rook_edges.md)
supplies the raster edge list. The greedy band-priority merge in
[`snap_pieces`](https://sagesteppe.github.io/lsed/reference/snap_pieces.md)
is the one graph step with no library primitive.
