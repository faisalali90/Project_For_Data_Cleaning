const path = require('node:path');
const fs = require('node:fs');
const express = require('express');
const { DatabaseSync } = require('node:sqlite');

const app = express();
const port = Number(process.env.PORT || 3000);
const rootDir = __dirname;
const dataDir = path.join(rootDir, 'data');
fs.mkdirSync(dataDir, { recursive: true });

const db = new DatabaseSync(path.join(dataDir, 'column-rack.sqlite'));
db.exec(`
  CREATE TABLE IF NOT EXISTS rule_sets (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL,
    source_file TEXT NOT NULL,
    config_json TEXT NOT NULL,
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
  );
  CREATE INDEX IF NOT EXISTS idx_rule_sets_source_file
    ON rule_sets(source_file, updated_at DESC);
`);

app.use(express.json({ limit: '2mb' }));
app.use(express.static(rootDir, { extensions: ['html'] }));

function serializeRuleSet(row) {
  return {
    id: row.id,
    name: row.name,
    sourceFile: row.source_file,
    config: JSON.parse(row.config_json),
    createdAt: row.created_at,
    updatedAt: row.updated_at
  };
}

app.get('/api/health', (req, res) => {
  res.json({ ok: true, service: 'column-rack-api' });
});

app.get('/api/rules', (req, res) => {
    const rows = db.prepare(`
    SELECT id, name, source_file, config_json, created_at, updated_at
    FROM rule_sets
    ORDER BY updated_at DESC, id DESC
  `).all();
  res.json(rows.map(serializeRuleSet));
});

app.get('/api/rules/latest', (req, res) => {
  const sourceFile = String(req.query.sourceFile || '').trim();
  if (!sourceFile) return res.status(400).json({ error: 'sourceFile is required' });
  const row = db.prepare(`
    SELECT id, name, source_file, config_json, created_at, updated_at
    FROM rule_sets
    WHERE source_file = ?
    ORDER BY updated_at DESC, id DESC
    LIMIT 1
  `).get(sourceFile);
  if (!row) return res.status(404).json({ error: 'No saved rules found for this file' });
  res.json(serializeRuleSet(row));
});

app.post('/api/rules', (req, res) => {
  const name = String(req.body?.name || '').trim();
  const sourceFile = String(req.body?.sourceFile || '').trim();
  const config = req.body?.config;
  if (!name || !sourceFile || !config || typeof config !== 'object') {
    return res.status(400).json({ error: 'name, sourceFile and config are required' });
  }

  const result = db.prepare(`
    INSERT INTO rule_sets (name, source_file, config_json)
    VALUES (?, ?, ?)
  `).run(name, sourceFile, JSON.stringify(config));
  const row = db.prepare(`
    SELECT id, name, source_file, config_json, created_at, updated_at
    FROM rule_sets WHERE id = ?
  `).get(result.lastInsertRowid);
  res.status(201).json(serializeRuleSet(row));
});

app.delete('/api/rules/:id', (req, res) => {
  const result = db.prepare('DELETE FROM rule_sets WHERE id = ?').run(Number(req.params.id));
  if (!result.changes) return res.status(404).json({ error: 'Rule set not found' });
  res.status(204).end();
});

app.use((req, res) => {
  res.sendFile(path.join(rootDir, 'data_cleaner_studio_8.html'));
});

app.listen(port, () => {
  console.log(`Column Rack Studio running at http://localhost:${port}`);
});