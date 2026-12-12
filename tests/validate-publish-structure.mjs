// Second independent Draft 2020-12 engine; Ajv and ajv-formats are local test tools.
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { resolve } from 'node:path';
import { readFileSync } from 'node:fs';

const require = process.env.MEIDAM_TEST_DEPS
  ? createRequire(resolve(process.env.MEIDAM_TEST_DEPS, 'package.json'))
  : createRequire(import.meta.url);
const Ajv2020 = require('ajv/dist/2020.js').default;
const addFormats = require('ajv-formats');
const ajv = new Ajv2020({ strict: false, validateFormats: true });
addFormats(ajv);

const read = (path) => JSON.parse(readFileSync(new URL(path, import.meta.url), 'utf8'));
const matrix = read('./fixtures/publish-found-030.json');
const validate = ajv.compile(read('../dist/standard/0.3.0/pet.schema.json'));
const target = (doc, parts) => parts.reduce((here, key) => here[key], doc);

for (const row of matrix.cases) {
  const doc = structuredClone(matrix.base);
  for (const [path, value] of Object.entries(row.set)) {
    const pieces = path.split('.');
    const key = pieces.pop();
    target(doc, pieces)[key] = value;
  }
  for (const path of row.remove) {
    const pieces = path.split('.');
    const key = pieces.pop();
    delete target(doc, pieces)[key];
  }
  assert.equal(validate(doc), row.schema_valid, row.id);
}
console.log(matrix.cases.length, 'casos estructurales coinciden en Ajv');
