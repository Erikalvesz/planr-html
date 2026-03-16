-- ═══════════════════════════════════════════════════════
--  PLANR — SQL de Configuração
--  Execute no SQL Editor do Supabase (Database > SQL Editor)
-- ═══════════════════════════════════════════════════════

-- ── 1. PROJETOS ──────────────────────────────────────────
CREATE TABLE IF NOT EXISTS planr_projects (
  id           BIGSERIAL PRIMARY KEY,
  user_id      UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  name         TEXT NOT NULL,
  description  TEXT DEFAULT '',
  color        TEXT DEFAULT '#3b82f6',
  emoji        TEXT DEFAULT '📁',
  start_date   DATE,
  end_date     DATE,
  progress     INTEGER DEFAULT 0,
  archived     BOOLEAN DEFAULT FALSE,
  created_at   TIMESTAMPTZ DEFAULT NOW(),
  updated_at   TIMESTAMPTZ DEFAULT NOW()
);

-- ── 2. TAREFAS ───────────────────────────────────────────
CREATE TABLE IF NOT EXISTS planr_tasks (
  id           BIGSERIAL PRIMARY KEY,
  project_id   BIGINT REFERENCES planr_projects(id) ON DELETE CASCADE NOT NULL,
  user_id      UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  name         TEXT NOT NULL,
  phase        TEXT DEFAULT 'Geral',
  sort_order   INTEGER DEFAULT 0,
  resp_name    TEXT DEFAULT '',
  resp_email   TEXT DEFAULT '',
  resp_color   TEXT DEFAULT '#3b82f6',
  type         TEXT DEFAULT 'task',     -- task | milestone
  status       TEXT DEFAULT 'planned',  -- planned | inprogress | done | delayed
  progress     INTEGER DEFAULT 0,       -- 0-100
  plan_start   DATE,
  plan_end     DATE,
  actual_start DATE,
  actual_end   DATE,
  notes        TEXT DEFAULT '',
  created_at   TIMESTAMPTZ DEFAULT NOW(),
  updated_at   TIMESTAMPTZ DEFAULT NOW()
);

-- ── 3. LEMBRETES ─────────────────────────────────────────
CREATE TABLE IF NOT EXISTS planr_reminders (
  id              BIGSERIAL PRIMARY KEY,
  user_id         UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
  project_id      BIGINT REFERENCES planr_projects(id) ON DELETE CASCADE,
  task_id         BIGINT REFERENCES planr_tasks(id) ON DELETE CASCADE,
  recipient_email TEXT NOT NULL,
  title           TEXT NOT NULL,
  message         TEXT DEFAULT '',
  remind_at       TIMESTAMPTZ NOT NULL,
  sent_at         TIMESTAMPTZ,          -- preenchido quando o e-mail for enviado
  created_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ── 4. ROW LEVEL SECURITY ────────────────────────────────
-- Cada usuário só vê e edita seus próprios dados

ALTER TABLE planr_projects  ENABLE ROW LEVEL SECURITY;
ALTER TABLE planr_tasks     ENABLE ROW LEVEL SECURITY;
ALTER TABLE planr_reminders ENABLE ROW LEVEL SECURITY;

-- Projetos: usuário vê apenas os seus
CREATE POLICY "projects_owner" ON planr_projects
  FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

-- Tarefas: usuário vê apenas as suas
CREATE POLICY "tasks_owner" ON planr_tasks
  FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

-- Lembretes: usuário vê apenas os seus
CREATE POLICY "reminders_owner" ON planr_reminders
  FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

-- ── 5. TRIGGERS updated_at ──────────────────────────────
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN NEW.updated_at = NOW(); RETURN NEW; END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER set_updated_at_projects
  BEFORE UPDATE ON planr_projects
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER set_updated_at_tasks
  BEFORE UPDATE ON planr_tasks
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- ── 6. ÍNDICES de performance ────────────────────────────
CREATE INDEX IF NOT EXISTS idx_projects_user  ON planr_projects(user_id);
CREATE INDEX IF NOT EXISTS idx_tasks_project  ON planr_tasks(project_id);
CREATE INDEX IF NOT EXISTS idx_tasks_user     ON planr_tasks(user_id);
CREATE INDEX IF NOT EXISTS idx_reminders_user ON planr_reminders(user_id);
CREATE INDEX IF NOT EXISTS idx_reminders_at   ON planr_reminders(remind_at) WHERE sent_at IS NULL;

-- ── FIM ──────────────────────────────────────────────────
-- Após executar este SQL com sucesso, abra o arquivo planr.html
-- no navegador, informe URL + API Key do Supabase e crie sua conta.
