import express from 'express';
import { config } from 'dotenv';

config();

const app = express();

// None of these routes sends a transaction yet.
const routes = [
    '/provideLiquidity/:address/:amount',
    '/removeLiquidity/:address/:amount',
    '/bridgeTransfer/:address/:amount',
    '/stake/:address/:amount/:duration',
    '/unstake/:address/:amount',
    '/claimRewards/:address',
];

for (const chain of ['eth', 'tezos']) {
    for (const route of routes) {
        app.post(`/${chain}${route}`, (_req, res) => {
            res.status(501).json({ error: 'Not implemented' });
        });
    }
}

const PORT = process.env.PORT || process.env.API_PORT || 3000;
app.listen(PORT, () => {
    console.log(`Server running on port ${PORT}`);
});
