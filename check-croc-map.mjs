import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const sourceFile = process.argv[2];
if (!sourceFile) {
    throw new Error('Usage: node check-croc-map.mjs <croc>/rtl/croc_pkg.sv');
}
const source = readFileSync(sourceFile, 'utf8');

function readRules(name) {
    const declaration = source.match(new RegExp(`\\b${name}\\s*=\\s*'\\{([\\s\\S]*?)\\};`));
    assert.ok(declaration, `Missing address map ${name}`);
    const entries = declaration[1].split(/\},\s*'?\{/);
    return entries.map((entry) => {
        const rule = entry.match(/idx:\s*([A-Za-z0-9_+]+),\s*start_addr:\s*32'h([0-9a-f_]+),\s*end_addr:\s*32'h([0-9a-f_]+)/i);
        assert.ok(rule, `Unrecognized rule in ${name}: ${entry.trim()}`);
        return {
            port: rule[1],
            start: Number.parseInt(rule[2].replaceAll('_', ''), 16),
            end: Number.parseInt(rule[3].replaceAll('_', ''), 16),
        };
    }).sort((left, right) => left.start - right.start);
}

function verifyRules(rules) {
    for (const [index, rule] of rules.entries()) {
        assert.ok(rule.start < rule.end, `Empty range for ${rule.port}`);
        assert.ok(index === 0 || rules[index - 1].end <= rule.start, `Overlap at ${rule.port}`);
    }
}

function route(rules, address) {
    return rules.find(({ start, end }) => start <= address && address < end)?.port ?? null;
}

const crossbar = readRules('CrocAddrMap');
const peripheral = readRules('PeriphAddrMap');
verifyRules(crossbar);
verifyRules(peripheral);
assert.equal(crossbar.length, 4);
assert.equal(peripheral.length, 8);

const cases = [
    [crossbar, 0x0fffffff, 'XbarPeriph'],
    [crossbar, 0x10000000, 'XbarBank0'],
    [crossbar, 0x100007ff, 'XbarBank0'],
    [crossbar, 0x10000800, 'XbarBank0+1'],
    [crossbar, 0x10001000, null],
    [crossbar, 0x20000000, 'XbarUser'],
    [crossbar, 0x7fffffff, 'XbarUser'],
    [crossbar, 0x80000000, null],
    [peripheral, 0x03001fff, null],
    [peripheral, 0x03002000, 'PeriphUart'],
    [peripheral, 0x03002fff, 'PeriphUart'],
    [peripheral, 0x03003000, null],
    [peripheral, 0x03005000, 'PeriphGpio'],
    [peripheral, 0x0300afff, 'PeriphTimer'],
    [peripheral, 0x0300b000, 'PeriphiDMA'],
];

for (const [rules, address, expected] of cases) {
    assert.equal(route(rules, address), expected, `Address 0x${address.toString(16)}`);
}

console.log(`PASS Croc: ${crossbar.length} crossbar ranges, ${peripheral.length} peripheral ranges, ${cases.length} address checks`);
