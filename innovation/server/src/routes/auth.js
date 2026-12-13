import express from 'express';
import { config } from '../config.js';
import { signToken, requireAuth } from '../middleware/auth.js';

const router = express.Router();

router.get('/roles', (_req, res) => {
  // Public metadata describing available academic RBAC roles (never includes passwords)
  res.json({
    roles: config.appAccounts.map((acc) => ({
      role: acc.role,
      username: acc.username,
      oracleUser: acc.oracleUser,
      oracleRole: acc.oracleRole,
      displayName: acc.displayName,
      description: acc.description,
    })),
  });
});

router.post('/login', (req, res) => {
  const { username, password, demoRole } = req.body || {};

  let account = null;

  // Allow explicit demo role quick-login only in local academic/dev environment
  if (demoRole && config.nodeEnv !== 'production') {
    account = config.appAccounts.find((a) => a.role === demoRole);
  } else if (username && password) {
    account = config.appAccounts.find(
      (a) => a.username.toLowerCase() === String(username).trim().toLowerCase() && a.password === String(password)
    );
  }

  if (!account) {
    return res.status(401).json({
      error: 'INVALID_CREDENTIALS',
      message: 'Invalid staff username or password.',
    });
  }

  const token = signToken(account);
  res.json({
    token,
    user: {
      username: account.username,
      role: account.role,
      oracleUser: account.oracleUser,
      oracleRole: account.oracleRole,
      displayName: account.displayName,
      description: account.description,
    },
  });
});

router.get('/me', requireAuth, (req, res) => {
  res.json({ user: req.user });
});

export default router;
