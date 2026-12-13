import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import path from 'path';
import { config } from './config.js';
import { initOraclePools, closeOraclePools, getPoolStatus } from './db/oracle.js';
import authRoutes from './routes/auth.js';
import publicRoutes from './routes/public.js';
import adminRoutes from './routes/admin.js';
import notificationRoutes from './routes/notifications.js';
import rulesRoutes from './routes/rules.js';
import auditRoutes from './routes/audit.js';
import analyticsRoutes from './routes/analytics.js';
import aiRoutes from './routes/ai.js';

const app = express();

app.use(
  helmet({
    crossOriginResourcePolicy: { policy: 'cross-origin' },
  })
);
app.use(
  cors({
    origin: [config.clientOrigin, 'http://localhost:5173', 'http://127.0.0.1:5173'],
    credentials: true,
  })
);
app.use(express.json({ limit: '1mb' }));

// Serve non-sensitive existing Phase II ERD design images for the Project Showcase
app.use(
  '/assets/docs',
  express.static(path.join(config.projectRoot, 'docs', 'design'), {
    extensions: ['png', 'svg'],
    index: false,
  })
);

app.get('/api/health', (_req, res) => {
  res.json({
    status: 'ok',
    service: 'KinTrace API',
    timestamp: new Date().toISOString(),
    oracle: getPoolStatus(),
    geminiConfigured: Boolean(config.gemini.apiKey),
  });
});

app.use('/api/auth', authRoutes);
app.use('/api/public', publicRoutes);
app.use('/api/admin', adminRoutes);
app.use('/api/notifications', notificationRoutes);
app.use('/api/rules', rulesRoutes);
app.use('/api/audit', auditRoutes);
app.use('/api/analytics', analyticsRoutes);
app.use('/api/ai', aiRoutes);

app.use((_req, res) => {
  res.status(404).json({ error: 'NOT_FOUND', message: 'API route not found.' });
});

app.use((err, _req, res, _next) => {
  console.error('[Server] Unhandled error:', err);
  res.status(500).json({ error: 'INTERNAL_ERROR', message: 'An unexpected server error occurred.' });
});

async function start() {
  try {
    await initOraclePools();
    const server = app.listen(config.port, () => {
      console.log(`[KinTrace API] Running on http://localhost:${config.port}`);
      console.log(`[KinTrace API] Oracle PDB: ${config.oracle.connectString}`);
      console.log(`[KinTrace API] Gemini AI: ${config.gemini.apiKey ? `ENABLED (${config.gemini.model})` : 'GUIDED FALLBACK (set GEMINI_API_KEY in innovation/server/.env for live Gemini)'}`);
    });

    const shutdown = async () => {
      console.log('\n[KinTrace API] Shutting down gracefully...');
      server.close(async () => {
        await closeOraclePools();
        process.exit(0);
      });
    };
    process.on('SIGINT', shutdown);
    process.on('SIGTERM', shutdown);
  } catch (err) {
    console.error('[KinTrace API] Startup failed:', err);
    process.exit(1);
  }
}

start();
