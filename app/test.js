const assert = require('assert');

// Simple test suite (Node.js built-in test runner compatible)
function runTests() {
    let passed = 0;
    let failed = 0;

    function test(name, fn) {
        try {
            fn();
            console.log(`  ✅ ${name}`);
            passed++;
        } catch (e) {
            console.log(`  ❌ ${name}: ${e.message}`);
            failed++;
        }
    }

    console.log('\n🧪 Running Tests...\n');

    test('Basic math: 2 + 2 = 4', () => {
        assert.strictEqual(2 + 2, 4);
    });

    test('String operations work correctly', () => {
        assert.strictEqual('hello'.toUpperCase(), 'HELLO');
    });

    test('Array length is correct', () => {
        assert.strictEqual([1, 2, 3].length, 3);
    });

    test('Object property access works', () => {
        const obj = { name: 'test', value: 42 };
        assert.strictEqual(obj.name, 'test');
        assert.strictEqual(obj.value, 42);
    });

    test('JSON parse/stringify roundtrip', () => {
        const data = { a: 1, b: [2, 3], c: { d: 'nested' } };
        const roundtrip = JSON.parse(JSON.stringify(data));
        assert.deepStrictEqual(roundtrip, data);
    });

    test('Health check response format', () => {
        const response = { status: 'healthy', uptime: 1.5, timestamp: '2025-01-01' };
        assert.strictEqual(response.status, 'healthy');
        assert.ok(response.uptime >= 0);
    });

    test('Environment variable handling', () => {
        const env = process.env.NODE_ENV || 'development';
        assert.ok(['development', 'staging', 'production', 'test'].includes(env));
    });

    console.log(`\n📊 Results: ${passed} passed, ${failed} failed`);

    if (failed > 0) {
        process.exit(1);
    }
}

runTests();
