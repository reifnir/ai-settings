# Global instructions

## Dependencies and tools

Never install dependencies or tools on the host: no `pip install`, `npm install`, `apt install`, virtualenvs and the like. Run anything that needs them from a container image instead, including one-off and specialist tools (converters, ML models, git-filter-repo and the like). Build or pull an image, bind-mount the working directory, run it, and let the image be the only footprint.

- Before using Docker, check that it is running (`docker info`). If it isn't, stop and tell the user that Docker needs to be started. Don't fall back to installing locally.
- Pass `--user $(id -u):$(id -g)` so output files aren't owned by root.
- Keep an image when it will be reused; remove it when it won't.
