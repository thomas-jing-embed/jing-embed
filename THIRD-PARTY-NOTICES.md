# Third-party notices

Jing-Embed itself is licensed under the GNU Affero General Public License v3.0
(AGPL-3.0-only — see [LICENSE](LICENSE)). It relies on the third-party
components listed below. Every one of them uses a license compatible with the
AGPL (Apache-2.0 and MIT are compatible with GPLv3-family licenses), so there
is no conflict between the project license and its dependencies.

## Software components

| Component | Version | License | Role |
|---|---|---|---|
| Quarkus | 3.40.1.2 | Apache-2.0 | Application framework (REST, config, health, metrics) |
| quarkus-mcp-server-http (Quarkiverse MCP) | 2.1.0 | Apache-2.0 | MCP Streamable HTTP server |
| Netty | 4.1.142.Final | Apache-2.0 | Network transport (HTTP/2) |
| DJL tokenizers (`ai.djl.huggingface:tokenizers`) | 0.40.0 | Apache-2.0 | bge-m3 / XLM-RoBERTa tokenization |
| ONNX Runtime (`com.microsoft.onnxruntime`) | 1.32.0 | MIT | Inference engine (CPU; optional CUDA variant) |

Transitive dependencies are managed by the Quarkus platform BOM; the Quarkus
project distributes its stack under Apache-2.0, and the underlying libraries
use permissive GPL-compatible licenses (Apache-2.0, MIT, BSD-class).

## Model weights (downloaded at runtime, never bundled)

| Model | Source | License |
|---|---|---|
| bge-m3 int8 (default) | `gpahal/bge-m3-onnx-int8` on HuggingFace | MIT |
| bge-m3 fp32 (official) | `BAAI/bge-m3` on HuggingFace / ModelScope | MIT |

The model files are not redistributed with the binary: each user downloads them
once on first start (HuggingFace, or the ModelScope mirror in mainland China),
which the MIT license of the weights permits. The bge-m3 weights themselves
derive from XLM-RoBERTa (MIT).

## License texts

- Apache License 2.0: <https://www.apache.org/licenses/LICENSE-2.0>
- MIT License: <https://opensource.org/license/mit>
- GNU AGPL v3.0: <https://www.gnu.org/licenses/agpl-3.0.html>
