const express = require('express');
const { z } = require('zod');
const pool = require('../../db/pool');
const requireAuth = require('../../middleware/auth');
const validate = require('../../middleware/validate');
const upload = require('../../middleware/upload');
const asyncHandler = require('../../utils/asyncHandler');
const { enqueueUploadedFile } = require('../../utils/mediaReviewQueue');

const router = express.Router();

const storySchema = z.object({
  body: z.object({
    companyId: z.number().int().positive().optional(),
    mediaUrl: z.string().optional(),
    caption: z.string().optional(),
    expiresInHours: z.number().int().positive().max(168).default(24),
  }),
});

let storyViewsSchemaReady = false;

async function ensureStoryViewsSchema() {
  if (storyViewsSchemaReady) return;

  await pool.query(`
    CREATE TABLE IF NOT EXISTS story_views (
      story_id INTEGER NOT NULL REFERENCES stories(id) ON DELETE CASCADE,
      user_id INTEGER REFERENCES users(id) ON DELETE SET NULL,
      viewer_key VARCHAR(80) NOT NULL,
      created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
      PRIMARY KEY (story_id, viewer_key)
    )
  `);
  await pool.query(`
    CREATE INDEX IF NOT EXISTS idx_story_views_story
    ON story_views(story_id, created_at DESC)
  `);

  storyViewsSchemaReady = true;
}

async function getStoryCompanyId(req, companyId) {
  if (req.user.role === 'company') {
    return req.user.id;
  }

  if (req.user.role === 'worker' && !companyId) {
    return null;
  }

  if (req.user.role !== 'worker') {
    const error = new Error('Forbidden');
    error.status = 403;
    throw error;
  }

  const permission = await pool.query(
    `SELECT 1
     FROM applications a
     JOIN jobs j ON j.id = a.job_id
     WHERE a.worker_id = $1
       AND j.company_id = $2
       AND a.status = 'accepted'
       AND a.can_post_company_posts = TRUE
     UNION ALL
     SELECT 1
     FROM company_team_members ctm
     WHERE ctm.worker_id = $1
       AND ctm.company_id = $2
       AND ctm.can_post_company_posts = TRUE
     LIMIT 1`,
    [req.user.id, companyId]
  );

  if (permission.rowCount === 0) {
    const error = new Error('You do not have permission to post stories for this company.');
    error.status = 403;
    throw error;
  }

  return companyId;
}

function canManageStory(story, userId) {
  return Number(story.company_id) === Number(userId) || Number(story.author_id) === Number(userId);
}

router.post('/', requireAuth, validate(storySchema), asyncHandler(async (req, res) => {
  const { companyId, mediaUrl, caption, expiresInHours } = req.validated.body;
  const storyCompanyId = await getStoryCompanyId(req, companyId);
  const result = await pool.query(
    `INSERT INTO stories (company_id, author_id, media_url, caption, expires_at)
     VALUES ($1, $2, $3, $4, CURRENT_TIMESTAMP + ($5 || ' hours')::interval)
     RETURNING *`,
    [storyCompanyId, req.user.id, mediaUrl || null, caption || null, expiresInHours]
  );
  res.status(201).json({ story: result.rows[0] });
}));

router.post('/upload', requireAuth, upload.single('media'), asyncHandler(async (req, res) => {
  const mediaUrl = await enqueueUploadedFile(req.file);
  res.status(201).json({ mediaUrl });
}));

router.get('/companies', asyncHandler(async (req, res) => {
  const result = await pool.query(
    `SELECT
       s.*,
       COALESCE(cp.company_name, wp.full_name) AS story_author_name,
       COALESCE(cp.logo, wp.profile_photo) AS story_author_avatar,
       u.role AS story_author_role,
       cp.company_name,
       cp.logo,
       cp.verification_status,
       wp.full_name,
       wp.profile_photo
     FROM stories s
     JOIN users u ON u.id = COALESCE(s.company_id, s.author_id)
     LEFT JOIN company_profiles cp ON cp.user_id = s.company_id
     LEFT JOIN worker_profiles wp ON wp.user_id = s.author_id
     WHERE s.expires_at > CURRENT_TIMESTAMP
       AND u.status = 'active'
     ORDER BY s.created_at DESC`
  );
  res.json({ stories: result.rows });
}));

router.get('/mine', requireAuth, asyncHandler(async (req, res) => {
  await ensureStoryViewsSchema();

  const result = await pool.query(
    `SELECT
       s.*,
       (SELECT COUNT(*)::int FROM story_views sv WHERE sv.story_id = s.id) AS views_total
     FROM stories s
     WHERE s.expires_at > CURRENT_TIMESTAMP
       AND (
         s.company_id = $1
         OR (s.company_id IS NULL AND s.author_id = $1)
       )
     ORDER BY s.created_at DESC`,
    [req.user.id]
  );

  res.json({ stories: result.rows });
}));

router.post('/:id/view', requireAuth, asyncHandler(async (req, res) => {
  await ensureStoryViewsSchema();

  const storyId = Number(req.params.id);
  if (!Number.isInteger(storyId) || storyId <= 0) {
    const error = new Error('Invalid story.');
    error.status = 400;
    throw error;
  }

  const storyResult = await pool.query(
    `SELECT id, company_id, author_id, expires_at
     FROM stories
     WHERE id = $1
     LIMIT 1`,
    [storyId]
  );

  if (!storyResult.rowCount) {
    const error = new Error('Story not found.');
    error.status = 404;
    throw error;
  }

  const story = storyResult.rows[0];
  if (new Date(story.expires_at).getTime() <= Date.now()) {
    return res.json({ ok: true, counted: false });
  }

  // Don't inflate stats when the author/company opens their own story.
  if (canManageStory(story, req.user.id) || req.user.role === 'company') {
    return res.json({ ok: true, counted: false });
  }

  const viewerKey = `user:${req.user.id}`;
  await pool.query(
    `INSERT INTO story_views (story_id, user_id, viewer_key)
     VALUES ($1, $2, $3)
     ON CONFLICT (story_id, viewer_key) DO NOTHING`,
    [storyId, req.user.id, viewerKey]
  );

  res.json({ ok: true, counted: true });
}));

router.delete('/:id', requireAuth, asyncHandler(async (req, res) => {
  const storyId = Number(req.params.id);
  if (!Number.isInteger(storyId) || storyId <= 0) {
    const error = new Error('Invalid story.');
    error.status = 400;
    throw error;
  }

  const existing = await pool.query(
    `SELECT id, company_id, author_id
     FROM stories
     WHERE id = $1
     LIMIT 1`,
    [storyId]
  );

  if (!existing.rowCount) {
    const error = new Error('Story not found.');
    error.status = 404;
    throw error;
  }

  if (!canManageStory(existing.rows[0], req.user.id)) {
    const error = new Error('You do not have permission to delete this story.');
    error.status = 403;
    throw error;
  }

  await pool.query('DELETE FROM stories WHERE id = $1', [storyId]);
  res.json({ ok: true });
}));

module.exports = router;
