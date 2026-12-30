# Offline property-assistant and image-screening evaluation

This is an evaluation harness, not a new historical production measurement. The
public repository does not include the deployed chatbot's execution traces, its
trusted answers, the original labeled photo dataset, or model prediction exports.
Use only approved, sanitized inputs; keep traces/images and per-property data
out of public Git. The tool emits aggregate metrics only.

## Agent

Each JSONL record contains `id`, `expected_fields`, `actual_fields` (objects),
`expected_tools`, `actual_tools` (ordered lists of tool names), and optionally
`before_ms` and `after_ms` measured on an identical lookup. A missing expected
field is an error; extra fields count against full task success. Exact match is
type-sensitive. Expected fields and tool sequences should be fixed independently
of model responses. Include ambiguous and no-result requests as well as successful
lookups, and benchmark both workflows under comparable load.

```sh
python evaluation/benchmark.py agent --traces /private/sanitized_traces.jsonl --out /private/agent_report.json
```

## Vision

Export one row per image from independently trained baseline, ResNet-50 and CLIP
models using the same positive class: `image_id,property_id,label,score_baseline,score_resnet50,score_clip`
and optional `latency_ms_baseline,latency_ms_resnet50,latency_ms_clip` fields.
The baseline may be a simple consistently trained classifier (e.g. logistic
regression over color/histogram features). Use held-out properties; validation and
test property/image IDs must be disjoint. Select thresholds on validation only,
then score all three models on the same untouched test images. Report image-level
precision/recall/F1, average precision, positive screening share and measured latency
when supplied. A positive screening share alone is not the automation rate.

```sh
python evaluation/benchmark.py vision --dev /private/validation.csv --test /private/test.csv --out /private/cv_report.json
```

Requirements: numpy, pandas, scikit-learn. Run the validation tests using
`python -m unittest discover -s tests -p test_benchmark.py`.
The five unit tests exercise metric semantics on fictional fixtures only; they
provide no evidence about the actual historical deployment.
