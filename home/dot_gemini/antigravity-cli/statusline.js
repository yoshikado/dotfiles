'use strict';

const fs = require('fs');

function formatTokens(n) {
  if (!Number.isFinite(n) || n <= 0) return '0';
  if (n >= 1e6) return (n / 1e6).toFixed(2) + 'M';
  if (n >= 1e5) return Math.round(n / 1e3) + 'k';
  if (n >= 1e3) return (n / 1e3).toFixed(1) + 'k';
  return String(Math.round(n));
}

function formatCost(cost) {
  if (!cost || typeof cost.total_usd !== 'number' || !Number.isFinite(cost.total_usd)) {
    return '';
  }
  const usd = cost.total_usd;
  const prefix = cost.estimated === false ? '$' : '~$';
  const amount = usd > 0 && usd < 0.01 ? usd.toFixed(4) : usd.toFixed(2);
  return prefix + amount;
}

let data;
try {
  const raw = fs.readFileSync(0, 'utf8').trim();
  if (!raw) process.exit(0);
  data = JSON.parse(raw);
} catch {
  process.exit(0);
}

const cw = data.context_window || {};
const pct = Number.isFinite(cw.used_percentage) ? Math.round(cw.used_percentage) : 0;
const inTok = formatTokens(cw.total_input_tokens);
const outTok = formatTokens(cw.total_output_tokens);

const color = pct >= 85 ? '\x1b[31m' : pct >= 60 ? '\x1b[33m' : '\x1b[32m';
const dim = '\x1b[2m';
const reset = '\x1b[0m';

const parts = [
  `${color}ctx ${pct}%${reset}`,
  `${inTok} in / ${outTok} out`,
];

const costStr = formatCost(data.cost);
if (costStr) parts.push(costStr);

parts.push(`${dim}/ponytail-review${reset}`);

process.stdout.write(parts.join(`${dim} · ${reset}`) + '\n');
