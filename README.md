# SwitchPost OpenAPI Specification

Machine-generated [OpenAPI 3.0](https://spec.openapis.org/oas/v3.0.3) specification for
the [SwitchPost](https://github.com/switchpost/switchpost) API.

## Usage

Download the latest spec from
[Releases](https://github.com/switchpost/switchpost-openapi/releases), or reference it
directly:

```bash
curl -LO https://github.com/switchpost/switchpost-openapi/releases/latest/download/openapi.json
```

## How It Works

The SwitchPost API server uses [huma](https://huma.rocks/) to derive the OpenAPI schema
from Go type parameters at compile time. On every SwitchPost release, the CI pipeline:

1. Builds the `switchpost` binary.
2. Runs `switchpost openapi` to emit the spec to stdout.
3. Pushes the updated `openapi.json` to this repository.
4. Semantic-release creates a new version with the spec attached as a release asset.

## License

Apache 2.0 -- see [LICENSE](LICENSE) for details.
