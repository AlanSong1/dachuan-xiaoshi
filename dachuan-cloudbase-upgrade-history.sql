-- Upgrade an existing Dachuan CloudBase installation. Run before updating the HTTP function.
BEGIN;
SELECT pg_advisory_xact_lock(479215,1);
DO $dc_base$
BEGIN
  IF to_regprocedure('public.dachuan_runtime_batch(jsonb,text)') IS NULL OR NOT EXISTS (
    SELECT 1 FROM dachuan_private.dc_pg_migrations WHERE name='001_initial.sql' AND sha256='146eff70030052060a53c8fb578ef01f064e992c18f2aaba183440161f372ee9'
  ) THEN
    RAISE EXCEPTION 'Expected the existing Dachuan CloudBase base migration';
  END IF;
END
$dc_base$;
DO $dc_migration$
DECLARE applied text;
BEGIN
  SELECT sha256 INTO applied FROM dachuan_private.dc_pg_migrations WHERE name='002_ai_conversations.sql';
  IF applied IS NULL THEN
    EXECUTE $dc_ddl$CREATE TABLE dachuan_private.dc_ai_conversations (
  id TEXT PRIMARY KEY,
  owner_key TEXT NOT NULL,
  title TEXT NOT NULL,
  created_at BIGINT NOT NULL,
  updated_at BIGINT NOT NULL
);
CREATE INDEX dc_ai_owner_updated ON dachuan_private.dc_ai_conversations(owner_key,updated_at DESC,id);
CREATE TABLE dachuan_private.dc_ai_turns (
  conversation_id TEXT NOT NULL REFERENCES dachuan_private.dc_ai_conversations(id) ON DELETE CASCADE,
  id TEXT NOT NULL,
  kind TEXT NOT NULL CHECK (kind IN ('chat','food')),
  question TEXT NOT NULL,
  answer TEXT NOT NULL,
  metadata TEXT NOT NULL CHECK (jsonb_typeof(metadata::jsonb)='object'),
  created_at BIGINT NOT NULL,
  PRIMARY KEY(conversation_id,id)
);
CREATE INDEX dc_ai_turn_time ON dachuan_private.dc_ai_turns(conversation_id,created_at,id);
CREATE INDEX dc_ai_turn_admin_time ON dachuan_private.dc_ai_turns(created_at DESC,conversation_id,id);
REVOKE ALL ON dachuan_private.dc_ai_conversations, dachuan_private.dc_ai_turns FROM PUBLIC;
$dc_ddl$;
    INSERT INTO dachuan_private.dc_pg_migrations(name,sha256) VALUES('002_ai_conversations.sql','62ac52d85f89e8cf7b7e655b7dfcf17dbc44d32fc1668a912d4602dc758acab8');
  ELSIF applied <> '62ac52d85f89e8cf7b7e655b7dfcf17dbc44d32fc1668a912d4602dc758acab8' THEN
    RAISE EXCEPTION 'Existing application migration checksum mismatch';
  END IF;
END
$dc_migration$;
INSERT INTO dachuan_private.dc_rpc_operations(id,arg_count,returns_rows,is_read,command) VALUES
('0c2c8af84e3529795c7253e2aa63b0a7f375e612f21d6265028dfcefe570f4c4', 7, true, true, $dc_command$SELECT conversation_id,id,created_at,kind,question,metadata,answer
    FROM dc_ai_turns WHERE created_at>=(($1->>0)::bigint) AND created_at<(($1->>1)::bigint) AND
    (created_at<(($1->>2)::bigint) OR (created_at=(($1->>3)::bigint) AND (conversation_id<(($1->>4)::text) OR (conversation_id=(($1->>5)::text) AND id<(($1->>6)::text)))))
    ORDER BY created_at DESC,conversation_id DESC,id DESC LIMIT 4$dc_command$),
('142a78d524e3f71b98b25ca951c37bad4b067dbad619fba123bcd8e407f37fb2', 2, true, true, $dc_command$SELECT t.id,t.kind,t.question,t.answer,t.metadata,t.created_at FROM dc_ai_turns t JOIN dc_ai_conversations c ON c.id=t.conversation_id
        WHERE c.id=(($1->>0)::text) AND c.owner_key=(($1->>1)::text) ORDER BY t.created_at,t.id$dc_command$),
('2223194928406f480f19e45cec0dbe42b8e9c145f36faa59c41731e8927d82ab', 2, true, true, $dc_command$SELECT created_at,kind,question,metadata,answer FROM dc_ai_turns
    WHERE conversation_id=(($1->>0)::text) AND id=(($1->>1)::text)$dc_command$),
('28e1385d6a8a353c1f63689dab3b9cad513e51d95e29221ae6b568a54a581a6e', 9, false, false, $dc_command$INSERT INTO dc_ai_turns(conversation_id,id,kind,question,answer,metadata,created_at)
      SELECT c.id,(($1->>0)::text),(($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::bigint) FROM dc_ai_conversations c WHERE c.id=(($1->>6)::text) AND c.owner_key=(($1->>7)::text)
      AND (SELECT COUNT(*) FROM dc_ai_turns t WHERE t.conversation_id=c.id)<(($1->>8)::bigint)
      ON CONFLICT(conversation_id,id) DO NOTHING$dc_command$),
('2cb10b2503318f9d03a39b8882909d0c179c30f43f63b9b119833c7aa5042709', 2, true, true, $dc_command$SELECT id,title,updated_at AS "updatedAt" FROM dc_ai_conversations
        WHERE owner_key=(($1->>0)::text) ORDER BY updated_at DESC,id LIMIT 101 OFFSET (($1->>1)::bigint)$dc_command$),
('660e27f6b8814fd0fb5b65baeb4a18a2f4567e2d972b907d5c440d77cc8643c3', 5, false, false, $dc_command$INSERT INTO dc_ai_conversations(id,owner_key,title,created_at,updated_at) VALUES((($1->>0)::text),(($1->>1)::text),(($1->>2)::text),(($1->>3)::bigint),(($1->>4)::bigint))
      ON CONFLICT(id) DO NOTHING$dc_command$),
('7acf9c60ecd2e9a38b695f8994b737b1989cb0cec3b6352043d64cfc0ff9b03d', 2, true, true, $dc_command$SELECT id,title,updated_at AS "updatedAt" FROM dc_ai_conversations WHERE id=(($1->>0)::text) AND owner_key=(($1->>1)::text)$dc_command$),
('86c5f7f0daf839a2086ddc31653df2480f509e19b451e6501cc9fab86f4e5a5d', 3, true, true, $dc_command$SELECT t.id,t.kind,t.question,t.answer,t.metadata,t.created_at FROM dc_ai_turns t
  JOIN dc_ai_conversations c ON t.conversation_id=c.id WHERE c.id=(($1->>0)::text) AND c.owner_key=(($1->>1)::text) AND t.id=(($1->>2)::text)$dc_command$),
('91232d51e4cf6d61b70b726bbc9b71416a453bccdccc3cf4179693d024baf2df', 1, true, true, $dc_command$SELECT owner_key FROM dc_ai_conversations WHERE id=(($1->>0)::text)$dc_command$),
('aafc26d808cc2d8fce3a6ce46073ee4c5946f56780df663ada7e62ad37eeb06b', 3, true, true, $dc_command$SELECT conversation_id,id,created_at,kind,substr(question,1,140) AS preview
    FROM dc_ai_turns WHERE created_at>=(($1->>0)::bigint) AND created_at<(($1->>1)::bigint) ORDER BY created_at DESC,conversation_id DESC,id DESC
    LIMIT 20 OFFSET (($1->>2)::bigint)$dc_command$),
('bf051e0c081c976b53e197362ec76e3502d21056410187c9f8ce08828f8fc8fc', 7, false, false, $dc_command$UPDATE dc_ai_conversations SET updated_at=(($1->>0)::bigint) WHERE id=(($1->>1)::text) AND owner_key=(($1->>2)::text) AND updated_at<(($1->>3)::bigint)
      AND EXISTS(SELECT 1 FROM dc_ai_turns WHERE conversation_id=(($1->>4)::text) AND id=(($1->>5)::text) AND created_at=(($1->>6)::bigint))$dc_command$),
('e138e844ee20899019bb4b0b7f218916bb0b8c444e7b0fb2193dd04402883f96', 2, true, true, $dc_command$SELECT CAST((created_at + 28800000) / 86400000 AS BIGINT) AS daynum,
    COUNT(*) AS total, SUM(CASE WHEN kind='food' THEN 1 ELSE 0 END) AS food
    FROM dc_ai_turns WHERE created_at>=(($1->>0)::bigint) AND created_at<(($1->>1)::bigint) GROUP BY 1 ORDER BY 1 DESC$dc_command$)
ON CONFLICT(id) DO UPDATE SET arg_count=excluded.arg_count,returns_rows=excluded.returns_rows,is_read=excluded.is_read,command=excluded.command;
NOTIFY pgrst, 'reload schema';
COMMIT;
