// Equipment Loan API (Track A: Cloud VM).
// Express app running on EC2, storing data in Amazon RDS for MySQL.
//
// Routes:
//   GET    /health          checks that the app can reach the database and shows
//                            which EC2 instance / AZ answered (useful behind the ALB)
//   POST   /loans           create a loan
//   GET    /loans           list loans (optional ?status=BORROWED)
//   GET    /loans/:loanId   read one loan
//   PUT    /loans/:loanId   update a loan (e.g. mark as RETURNED)
//   DELETE /loans/:loanId   delete a loan
const express = require('express');
const crypto = require('crypto');

const VALID_STATUSES = ['BORROWED', 'RETURNED', 'OVERDUE'];
const REQUIRED_FIELDS = ['equipmentName', 'borrowerName', 'borrowerId', 'dueDate'];
const UPDATABLE_FIELDS = {
  equipmentName: 'equipment_name',
  borrowerName: 'borrower_name',
  borrowerId: 'borrower_id',
  dueDate: 'due_date',
  status: 'status',
  notes: 'notes',
};

class ValidationError extends Error {}

function isValidDate(value) {
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)) return false;
  const d = new Date(`${value}T00:00:00Z`);
  return !Number.isNaN(d.getTime()) && d.toISOString().slice(0, 10) === value;
}

function today() {
  return new Date().toISOString().slice(0, 10);
}

// Convert a database row (snake_case) to the API shape (camelCase).
function toLoan(row) {
  return {
    loanId: row.loan_id,
    equipmentName: row.equipment_name,
    borrowerName: row.borrower_name,
    borrowerId: row.borrower_id,
    loanDate: row.loan_date,
    dueDate: row.due_date,
    returnDate: row.return_date,
    status: row.status,
    notes: row.notes,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

function createApp(pool, instance = { instanceId: 'local', availabilityZone: 'local' }) {
  const app = express();
  app.use(express.json());

  // Request log line (visible with: journalctl -u equipment-loan-api -f)
  app.use((req, res, next) => {
    res.on('finish', () => console.log(`${req.method} ${req.originalUrl} -> ${res.statusCode}`));
    next();
  });

  app.get('/', (req, res) => {
    res.json({ service: 'equipment-loan-api', track: 'A (ALB + Auto Scaling EC2 + RDS MySQL)', docs: '/health, /loans' });
  });

  // Connectivity check: EC2 -> RDS
  app.get('/health', async (req, res) => {
    try {
      const [rows] = await pool.query('SELECT NOW() AS dbTime, VERSION() AS dbVersion, DATABASE() AS dbName');
      res.json({ status: 'ok', database: 'connected', ...rows[0], ...instance });
    } catch (err) {
      res.status(503).json({ status: 'error', database: 'unreachable', code: err.code, ...instance });
    }
  });

  // CREATE
  app.post('/loans', async (req, res) => {
    const body = req.body || {};
    const missing = REQUIRED_FIELDS.filter((f) => !String(body[f] ?? '').trim());
    if (missing.length) throw new ValidationError(`Missing required fields: ${missing.join(', ')}`);
    if (!isValidDate(body.dueDate)) throw new ValidationError("'dueDate' must be a date in YYYY-MM-DD format");
    const loanDate = body.loanDate || today();
    if (!isValidDate(loanDate)) throw new ValidationError("'loanDate' must be a date in YYYY-MM-DD format");

    const loanId = crypto.randomUUID();
    await pool.execute(
      `INSERT INTO loans (loan_id, equipment_name, borrower_name, borrower_id, loan_date, due_date, status, notes)
       VALUES (?, ?, ?, ?, ?, ?, 'BORROWED', ?)`,
      [loanId, body.equipmentName.trim(), body.borrowerName.trim(), String(body.borrowerId).trim(),
        loanDate, body.dueDate, body.notes || null],
    );
    const [rows] = await pool.execute('SELECT * FROM loans WHERE loan_id = ?', [loanId]);
    res.status(201).json(toLoan(rows[0]));
  });

  // READ (list)
  app.get('/loans', async (req, res) => {
    const status = req.query.status ? String(req.query.status).toUpperCase() : null;
    if (status && !VALID_STATUSES.includes(status)) {
      throw new ValidationError(`status must be one of ${VALID_STATUSES.join(', ')}`);
    }
    const [rows] = status
      ? await pool.execute('SELECT * FROM loans WHERE status = ? ORDER BY created_at DESC', [status])
      : await pool.execute('SELECT * FROM loans ORDER BY created_at DESC');
    res.json({ count: rows.length, items: rows.map(toLoan) });
  });

  // READ (one)
  app.get('/loans/:loanId', async (req, res) => {
    const [rows] = await pool.execute('SELECT * FROM loans WHERE loan_id = ?', [req.params.loanId]);
    if (!rows.length) return res.status(404).json({ message: `Loan ${req.params.loanId} not found` });
    res.json(toLoan(rows[0]));
  });

  // UPDATE
  app.put('/loans/:loanId', async (req, res) => {
    const body = req.body || {};
    const updates = {};
    for (const [field, column] of Object.entries(UPDATABLE_FIELDS)) {
      if (field in body) updates[column] = body[field];
    }
    if (!Object.keys(updates).length) {
      throw new ValidationError(`Provide at least one of: ${Object.keys(UPDATABLE_FIELDS).join(', ')}`);
    }
    if ('status' in updates) {
      updates.status = String(updates.status).toUpperCase();
      if (!VALID_STATUSES.includes(updates.status)) {
        throw new ValidationError(`status must be one of ${VALID_STATUSES.join(', ')}`);
      }
      if (updates.status === 'RETURNED') updates.return_date = today();
    }
    if ('due_date' in updates && !isValidDate(updates.due_date)) {
      throw new ValidationError("'dueDate' must be a date in YYYY-MM-DD format");
    }

    const columns = Object.keys(updates);
    const [result] = await pool.execute(
      `UPDATE loans SET ${columns.map((c) => `${c} = ?`).join(', ')} WHERE loan_id = ?`,
      [...columns.map((c) => updates[c]), req.params.loanId],
    );
    if (result.affectedRows === 0) return res.status(404).json({ message: `Loan ${req.params.loanId} not found` });
    const [rows] = await pool.execute('SELECT * FROM loans WHERE loan_id = ?', [req.params.loanId]);
    res.json(toLoan(rows[0]));
  });

  // DELETE
  app.delete('/loans/:loanId', async (req, res) => {
    const [result] = await pool.execute('DELETE FROM loans WHERE loan_id = ?', [req.params.loanId]);
    if (result.affectedRows === 0) return res.status(404).json({ message: `Loan ${req.params.loanId} not found` });
    res.json({ message: `Loan ${req.params.loanId} deleted` });
  });

  app.use((req, res) => res.status(404).json({ message: `Route ${req.method} ${req.path} not found` }));

  // Error handler (Express 5 forwards errors thrown in async handlers here)
  // eslint-disable-next-line no-unused-vars
  app.use((err, req, res, next) => {
    if (err instanceof ValidationError) return res.status(400).json({ message: err.message });
    if (err.type === 'entity.parse.failed') return res.status(400).json({ message: 'Request body must be valid JSON' });
    console.error(err);
    res.status(500).json({ message: 'Internal server error', code: err.code });
  });

  return app;
}

module.exports = { createApp };
