import { execFileSync } from 'node:child_process';
import { readFileSync } from 'node:fs';

const cliFiles = process.argv.slice(2);
const files =
  cliFiles.length > 0
    ? cliFiles
    : execFileSync('git', ['ls-files', '-z'], { encoding: 'utf8' }).split('\0').filter(Boolean);

const errors = [];

for (const file of files) {
  const buffer = readFileSync(file);
  // Skip binary files (NUL byte heuristic matching git)
  if (buffer.includes(0x00)) {
    continue;
  }

  let line = 1;
  let col = 1;

  for (let i = 0; i < buffer.length; i += 1) {
    const byte = buffer[i];
    if (byte === 0x08) {
      errors.push(`${file}:${line}:${col}: Found forbidden control byte 0x08 (\\x08)`);
    }
    if (byte === 0x0a) {
      line += 1;
      col = 1;
    } else {
      col += 1;
    }
  }
}

if (errors.length > 0) {
  for (const error of errors) {
    console.error(error);
  }
  process.exit(1);
}
