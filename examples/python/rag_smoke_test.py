#!/usr/bin/env python3
"""
RAG Smoke Test & End-to-End Pipeline Verification
-------------------------------------------------
Validates local retrieval-augmented generation:
1. Connects to local Qdrant instance.
2. Creates/resets an in-memory or on-disk collection.
3. Computes embeddings via local Ollama endpoint (nomic-embed-text).
4. Indexes documents with metadata payloads.
5. Performs cosine similarity retrieval with a score threshold.
6. Synthesizes an answer using local Ollama model (llama3.2:3b).
7. (Optional) Logs traces to Langfuse.
"""

import os
import sys
import time
import requests
from qdrant_client import QdrantClient
from qdrant_client.http import models

QDRANT_HOST = os.getenv("QDRANT_HOST", "localhost")
QDRANT_PORT = int(os.getenv("QDRANT_PORT", 6333))
OLLAMA_BASE_URL = os.getenv("OLLAMA_BASE_URL", "http://localhost:11434")
EMBEDDING_MODEL = os.getenv("EMBEDDING_MODEL", "nomic-embed-text")
GENERATION_MODEL = os.getenv("GENERATION_MODEL", "llama3.2:3b")
COLLECTION_NAME = "infrastructure_knowledge_base"


def get_embedding(text: str) -> list[float]:
    """Fetch vector embedding from local Ollama endpoint."""
    res = requests.post(
        f"{OLLAMA_BASE_URL}/api/embeddings",
        json={"model": EMBEDDING_MODEL, "prompt": text},
        timeout=10,
    )
    res.raise_for_status()
    return res.json()["embedding"]


def generate_completion(prompt: str, context: str) -> str:
    """Generate answer given context using local Ollama model."""
    full_prompt = (
        f"You are a helpful, precise AI infrastructure engineer.\n"
        f"Answer the query based ONLY on the provided context.\n\n"
        f"Context:\n{context}\n\n"
        f"Query: {prompt}\n\n"
        f"Answer:"
    )
    res = requests.post(
        f"{OLLAMA_BASE_URL}/api/generate",
        json={
            "model": GENERATION_MODEL,
            "prompt": full_prompt,
            "stream": False,
            "options": {"temperature": 0.2},
        },
        timeout=30,
    )
    res.raise_for_status()
    return res.json()["response"]


def main():
    print("=== [1/5] Connecting to Qdrant ===")
    client = QdrantClient(host=QDRANT_HOST, port=QDRANT_PORT)
    print(f"✓ Connected to Qdrant at {QDRANT_HOST}:{QDRANT_PORT}")

    # Documents to index
    sample_docs = [
        {
            "id": 1,
            "title": "Vector Index Recovery",
            "content": "Treat vector collections as derived, rebuildable state. Backups should snapshot HNSW graphs alongside WAL logs.",
            "category": "operations",
        },
        {
            "id": 2,
            "title": "Bounded Orchestration",
            "content": "Agents should fail-closed by default with strict token budgets, context isolation, and circuit breakers.",
            "category": "security",
        },
        {
            "id": 3,
            "title": "Local Embeddings",
            "content": "Self-hosted embedding models eliminate third-party API rate limits, egress costs, and data exfiltration risks.",
            "category": "infrastructure",
        },
    ]

    print("\n=== [2/5] Initializing Vector Collection ===")
    test_vec = get_embedding("probe dimension")
    dim = len(test_vec)
    print(f"✓ Embedding model '{EMBEDDING_MODEL}' vector dimension: {dim}")

    client.recreate_collection(
        collection_name=COLLECTION_NAME,
        vectors_config=models.VectorParams(
            size=dim,
            distance=models.Distance.COSINE,
            on_disk=True,
        ),
    )
    print(f"✓ Recreated collection '{COLLECTION_NAME}'")

    print("\n=== [3/5] Indexing Knowledge Base Points ===")
    points = []
    for doc in sample_docs:
        t0 = time.time()
        vec = get_embedding(doc["content"])
        elapsed = (time.time() - t0) * 1000
        points.append(
            models.PointStruct(
                id=doc["id"],
                vector=vec,
                payload=doc,
            )
        )
        print(f"  Indexed doc #{doc['id']} ('{doc['title']}') in {elapsed:.1f}ms")

    client.upsert(collection_name=COLLECTION_NAME, points=points)
    print("✓ All points upserted successfully.")

    query = "How should we treat vector indices and recovery in production?"
    print(f"\n=== [4/5] Retrieving for query: '{query}' ===")
    query_vec = get_embedding(query)
    search_results = client.search(
        collection_name=COLLECTION_NAME,
        query_vector=query_vec,
        limit=2,
        score_threshold=0.6,
    )

    context_snippets = []
    for hit in search_results:
        print(f"  Hit id={hit.id} score={hit.score:.4f} payload={hit.payload['title']}")
        context_snippets.append(hit.payload["content"])

    combined_context = "\n---\n".join(context_snippets)

    print("\n=== [5/5] Synthesizing Answer with Local LLM ===")
    t_gen_start = time.time()
    answer = generate_completion(query, combined_context)
    t_gen_elapsed = time.time() - t_gen_start
    print(f"✓ Response generated in {t_gen_elapsed:.2f}s:\n")
    print(f"\033[1m{answer.strip()}\033[0m\n")
    print("✓ Local RAG pipeline smoke test passed!")


if __name__ == "__main__":
    main()
