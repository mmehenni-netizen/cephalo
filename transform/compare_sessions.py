"""Compatibility shim for the packaged comparison module."""

from ceph_landmarks.compare import *  # noqa: F401,F403
from ceph_landmarks.compare import _deep_merge, _parse_indices, ac, cl, main

if __name__ == "__main__":
    raise SystemExit(main())
