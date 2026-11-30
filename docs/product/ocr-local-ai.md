# Local AI OCR: decision record (2026-11-30)

Question: replace or augment Apple Vision with an on-device AI model for receipt recognition. Candidate from the owner: MiniCPM-OCR (github.com/OpenBMB/MiniCPM-OCR).

## Facts (from the repo docs, checked 2026-11-30)
- MiniCPM-OCR 1.0: 1.3B parameters, SigLIP encoder + Qwen3.5 language model, Apache-2.0.
- Primary languages: Chinese and English. Vietnamese is not listed. Fine-tuning tutorials exist (French handwriting).
- Runs through vLLM, SGLang, llama.cpp, Ollama. Mobile: a demo app (MiniCPM-V-Apps, TestFlight) runs it on iOS; there is no Swift SDK to embed.
- Region-level scoring model "Jev" (2B) flags regions that need review; server-side pipeline in the SDK.

## Why not in 1.0
1. Vietnamese (diacritics, thousand separators, VN receipt layouts) is the primary market and is not a supported language. Unverified accuracy on VN thermal receipts is a bigger risk than Vision's known behaviour (vi-VT verified).
2. Integration cost: llama.cpp + a GGUF of a 1.3B VLM (hundreds of MB to over 1 GB download), memory pressure on older iPhones, App Review/size implications, and no maintained Swift package.
3. The measured defects were in our parser (columns, whole-word keywords, wrapped names, noise), not only in recognition. Those are fixed and covered by fixture tests (ReceiptParserTests, 62 tests in the package).

## Plan
1. Ship 1.0 with Vision + the new parser. Keep the "items + charges vs printed total" check in the review screen.
2. Collect 20-30 real Vietnamese receipt photos (owner), keep them as private fixtures, and measure item-level accuracy of: Vision + parser, iOS 26 `RecognizeDocumentsRequest` (table-aware, behind `#available`), and MiniCPM-OCR through llama.cpp on a Mac first.
3. Adopt a model only if it beats Vision + parser by a clear margin on those photos and the download is optional (on-demand resource, Pro-gated), with Vision as the fallback.
