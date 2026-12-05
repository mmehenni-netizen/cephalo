from __future__ import annotations

import tempfile
import unittest
from pathlib import Path

from ceph_landmarks.agent import (
    AgentConfig,
    BookStore,
    CephalometryAgent,
    chunk_text,
)


class TestAgent(unittest.TestCase):
    def test_chunk_store_search_and_duplicate_ingest(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            book = root / "reference.txt"
            book.write_text(
                "SNA is the angle between the sella, nasion, and point A.",
                encoding="utf-8",
            )
            store = BookStore(root / "library.json")
            first = store.add_book(book, title="Cephalometric Reference")
            second = store.add_book(book, title="Cephalometric Reference")
            results = store.search("SNA angle sella nasion", top_k=3)
            self.assertFalse(first["duplicate"])
            self.assertTrue(second["duplicate"])
            self.assertEqual(first["chunks_added"], 1)
            self.assertTrue(results)
            self.assertIn("SNA", results[0].chunk.text)

    def test_chunk_overlap_and_normalization(self):
        chunks = chunk_text(
            "First sentence.  Second   sentence.\n\nThird sentence.",
            source="test.txt",
            chunk_size=100,
            overlap=20,
        )
        self.assertTrue(chunks)
        self.assertEqual(chunks[0].source, "test.txt")
        self.assertNotIn("  ", chunks[0].text)

    def test_extractive_answer_has_confidence_and_sources(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            book = root / "reference.txt"
            book.write_text(
                "The ANB angle compares the relative sagittal positions "
                "of the maxilla and mandible.",
                encoding="utf-8",
            )
            agent = CephalometryAgent(
                AgentConfig(store_path=root / "library.json", top_k=3)
            )
            agent.ingest_book(book, title="Cephalometry Reference")
            response = agent.answer("What does the ANB angle compare?")
            self.assertIn("Summary", response.answer)
            self.assertIn("Confidence", response.answer)
            self.assertIn("Sources", response.answer)
            self.assertTrue(response.citations)
            self.assertGreaterEqual(response.confidence, 0.0)

    def test_no_references_is_explicit(self):
        with tempfile.TemporaryDirectory() as directory:
            agent = CephalometryAgent(
                AgentConfig(store_path=Path(directory) / "missing.json")
            )
            response = agent.answer("A question without imported evidence")
            self.assertEqual(response.confidence, 0.0)
            self.assertIn("do not establish", response.answer)
            self.assertEqual(response.citations, [])


if __name__ == "__main__":
    unittest.main()
