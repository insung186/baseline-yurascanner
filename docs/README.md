# YuraScanner Baseline Notes

This directory separates notes by concern:

- `projects/`: target-application runbooks and project-specific adaptation notes
- `providers/`: LLM provider configuration shared across target applications

Current files:

- `setup.md`: local Node/Puppeteer/CLI setup
- `projects/mindskip/runbook.md`: how to run YuraScanner on MindSkip
- `projects/mindskip/adaptation-notes.md`: why the local YuraScanner compatibility changes exist
- `projects/mindskip/student-deepseek-run-analysis-2026-05-19.md`: analysis of the complete MindSkip student-side DeepSeek run
- `projects/mindskip/mindskip-yurascanner-results-2026-05-24.md`: student/admin coverage and XSS result analysis for MindSkip
- `projects/mall/runbook.md`: how to run YuraScanner on mall
- `projects/mall/adaptation-notes.md`: mall app wrapper and login compatibility notes
- `projects/mogu/runbook.md`: how to run YuraScanner on mogu
- `projects/mogu/adaptation-notes.md`: mogu modal-login wrapper and registration notes
- `projects/zfile/yura-admin-001-run-analysis-2026-06-02.md`: analysis of the incomplete ZFile admin run, coverage, and XSS result count
- `providers/newapi.md`: NewAPI / GLM / DeepSeek API configuration, API timeout, and connectivity smoke test for the OpenAI SDK bridge
- `providers/minimax.md`: legacy MiniMax API configuration for reproducing earlier runs
