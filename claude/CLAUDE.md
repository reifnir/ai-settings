# Global instructions

## Prefer containerized tools

Run one-off and specialist tools (converters, ML models, git-filter-repo and the like) from container images rather than installing them on the machine. Build or pull an image, bind-mount the working directory, run it, and let the image be the only footprint.

- Pass `--user $(id -u):$(id -g)` so output files aren't owned by root.
- Keep an image when it will be reused; remove it when it won't.
