const assert = require('node:assert');
const { spawn } = require('node:child_process');
const net = require('node:net');
const os = require('node:os');
const path = require('node:path');
const { after, before, test } = require('node:test');

const routes = [
    '/provideLiquidity/addr/1',
    '/removeLiquidity/addr/1',
    '/bridgeTransfer/addr/1',
    '/stake/addr/1/60',
    '/unstake/addr/1',
    '/claimRewards/addr',
];

let server;
let port;

const freePort = () => new Promise((resolve) => {
    const probe = net.createServer().listen(0, () => {
        const { port } = probe.address();
        probe.close(() => resolve(port));
    });
});

before(async () => {
    port = await freePort();
    const env = { ...process.env, PORT: String(port) };
    delete env.API_PORT;
    // Run outside the repository so that no local .env file is loaded.
    server = spawn(process.execPath, [path.resolve(__dirname, '../dist/server.js')], {
        cwd: os.tmpdir(),
        env,
    });
    await new Promise((resolve, reject) => {
        const timer = setTimeout(() => reject(new Error('server did not start')), 10000);
        server.stdout.on('data', (data) => {
            if (String(data).includes('Server running')) {
                clearTimeout(timer);
                if (String(data).includes(`port ${port}`)) resolve();
                else reject(new Error(`PORT was ignored: ${String(data).trim()}`));
            }
        });
        server.on('exit', (code) => reject(new Error(`server exited with ${code}`)));
    });
});

after(() => server.kill());

for (const chain of ['eth', 'tezos']) {
    for (const route of routes) {
        test(`POST /${chain}${route} returns 501`, async () => {
            const res = await fetch(`http://127.0.0.1:${port}/${chain}${route}`, { method: 'POST' });
            assert.strictEqual(res.status, 501);
        });
    }
}
