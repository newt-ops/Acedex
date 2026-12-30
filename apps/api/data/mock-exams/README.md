# Mock Exam JSON Papers

Drop NotebookLM-generated mock exam JSON files in this folder (e.g. `MAT-MOCK-V1.json`, `PHY-MOCK-V1.json`) and run:

```powershell
npm run seed:mock-exams --workspace=@acedex/api
```

- Mathematics: **50 questions**, `durationMinutes: 180`
- Other subjects (`PHY`, `CHE`, `BIO`, `ENG`, `ECO`, `GEO`, `HIS`, `SAT`): **100 questions**, `durationMinutes: 150`
- Seeder validates every file against `MockExamSeedFileSchema`, warns on duplicate questions across versions of the same subject, and separates answer keys into `mock_exam_answer_keys`.
