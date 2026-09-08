# 📐 AI Infrastructure Capacity Planning & Sizing Guide

This guide outlines formulas and baseline heuristics for sizing RAM, VRAM, and disk storage for self-hosted retrieval infrastructure.

---

## 1. Vector Database Sizing (Qdrant)

### Vector Memory Calculation
For a collection of $N$ vectors with dimension $D$ using 32-bit floating point precision (`float32`):

$$\text{Raw Vector Size} = N \times D \times 4 \text{ bytes}$$

**Example:** 1,000,000 points with `nomic-embed-text` ($D = 768$):
- $\text{Raw Vectors} = 1,000,000 \times 768 \times 4 \approx 3.07\text{ GB}$

### HNSW Index Overhead
The Hierarchical Navigable Small World (HNSW) graph introduces an indexing memory overhead:
- With $M = 16$ (edges per node): $\approx 1.2\times$ to $1.5\times$ vector raw size.
- **Estimated RAM needed:** $\approx 4.6\text{ GB}$.

### On-Disk Vector Optimization (`on_disk: true`)
Qdrant allows offloading raw vector storage and payloads to disk via memory-mapped files (`mmap`), retaining only the HNSW graph or quantized vectors in RAM:
- **RAM footprint reduction:** $70\% - 85\%$.
- **Trade-off:** Slightly higher p95 latency under high concurrency if IOPS is constrained.

---

## 2. Model Inference & VRAM Sizing (Ollama)

### Quantized Weights Sizing
For a model with $P$ billion parameters quantized to $B$ bits (e.g. Q4_K_M $\approx 4.5$ bits/weight):

$$\text{Model Weights VRAM} \approx P \times \frac{B}{8} \times 1.2 \text{ (runtime buffer)}$$

| Model | Parameters | Quantization | Required VRAM | Context Window (4K) | Recommended Hardware |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `nomic-embed-text` | 137M | F16 | ~0.6 GB | ~0.2 GB | CPU / Integrated GPU |
| `bge-m3` | 567M | F16 | ~1.8 GB | ~0.4 GB | 4GB GPU / Fast CPU |
| `llama3.2:3b` | 3.2B | Q4_K_M | ~2.4 GB | ~0.8 GB | 6GB+ GPU / 16GB RAM |
| `qwen2.5:7b` | 7.6B | Q4_K_M | ~5.2 GB | ~1.5 GB | 8GB+ GPU / 32GB RAM |

---

## 3. Storage & Backup Overhead

| Component | Retention Target | Sizing Formula |
| :--- | :--- | :--- |
| **Qdrant WAL (Write-Ahead Log)** | 100MB buffer | Max 500MB disk |
| **Qdrant Snapshots** | 7 days daily | $7 \times \text{Collection Disk Size}$ |
| **PostgreSQL (Langfuse Traces)** | 30 days retention | ~2 KB per traced LLM generation |
| **Prometheus TSDB** | 15 days retention | ~2 bytes per sample $\times$ scrape frequency |

---

## 4. Operational Recommendations

1. **Memory Swappiness:** Set `vm.swappiness=1` on host to avoid swapping hot vector cache to disk.
2. **File Descriptors:** Increase `ulimit -n 65535` on the Qdrant host to support high concurrency gRPC connections.
3. **Storage Medium:** Always host `/qdrant/storage` on NVMe SSDs for consistent p99 search latency.
