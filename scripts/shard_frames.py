#!/usr/bin/env python3
"""shard_frames.py TOTAL SHARDS INDEX -> comma-separated frame numbers for this shard (contiguous slices)."""
import sys
if len(sys.argv) != 4:
    sys.exit(__doc__)
total, shards, index = map(int, sys.argv[1:4])
a, b = total * index // shards, total * (index + 1) // shards
print(",".join(str(i) for i in range(a, b)))
