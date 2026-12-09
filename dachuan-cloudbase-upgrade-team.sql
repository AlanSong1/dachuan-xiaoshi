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
DO $dc_migration$
DECLARE applied text;
BEGIN
  SELECT sha256 INTO applied FROM dachuan_private.dc_pg_migrations WHERE name='003_team_access.sql';
  IF applied IS NULL THEN
    EXECUTE $dc_ddl$CREATE TABLE dachuan_private.dc_team_members (
  account_id TEXT PRIMARY KEY NOT NULL,
  reference TEXT UNIQUE NOT NULL,
  display_name TEXT NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('pending','approved','revoked')),
  requested_at BIGINT NOT NULL,
  revision INTEGER NOT NULL DEFAULT 0
);
CREATE INDEX dc_team_status_requested ON dachuan_private.dc_team_members(status,requested_at,reference);
REVOKE ALL ON dachuan_private.dc_team_members FROM PUBLIC;
$dc_ddl$;
    INSERT INTO dachuan_private.dc_pg_migrations(name,sha256) VALUES('003_team_access.sql','ba9151202cae78c6b349127b474d741fc37cfbfd9196ca5b7dfeab276e35b5ee');
  ELSIF applied <> 'ba9151202cae78c6b349127b474d741fc37cfbfd9196ca5b7dfeab276e35b5ee' THEN
    RAISE EXCEPTION 'Existing application migration checksum mismatch';
  END IF;
END
$dc_migration$;
INSERT INTO dachuan_private.dc_rpc_operations(id,arg_count,returns_rows,is_read,command) VALUES
('0033e074672bea7469a1cd30422f3922669d0dcb210b20d31040990b5883b55b', 14, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::text),(($1->>7)::text),(($1->>8)::text),(($1->>9)::text),(($1->>10)::text),(($1->>11)::text),(($1->>12)::text),(($1->>13)::text))$dc_command$),
('01b159be3656fe3f493cc636a0f4e89e5a3889979ea7e37942827e86bec5b06f', 4, true, false, $dc_command$DELETE FROM dc_android_oauth_tickets
    WHERE ticket_hash=(($1->>0)::text) AND origin=(($1->>1)::text) AND challenge=(($1->>2)::text) AND expires_at>(($1->>3)::bigint)
    RETURNING account_id, next$dc_command$),
('0589d01e9ad2e096c1d17855046fb20325a5f95df01ce0141ddd0b7d4e4ab297', 3, false, false, $dc_command$INSERT INTO dc_campus_preferences(user_id,tags,personalized) VALUES((($1->>0)::text),(($1->>1)::text),(($1->>2)::boolean))
    ON CONFLICT(user_id) DO UPDATE SET tags=excluded.tags,personalized=excluded.personalized$dc_command$),
('0607cb92ad54008970bbe1c8268c95b3ac30a94a4d6438291c5ee22b0c06d200', 1, true, true, $dc_command$SELECT reference,status FROM dc_team_members WHERE account_id=(($1->>0)::text)$dc_command$),
('070fab655e0267acbebf8f0b776821546466bb7e58cffaaeb2a2882b3688cbdc', 1, true, true, $dc_command$SELECT session_hash,parent_id,snapshot FROM dc_search_records WHERE id=(($1->>0)::text)$dc_command$),
('07b128e02d985b7b10599da160fc9c0a151ebc1371cb79b0cdc2e992fbfed9ed', 30, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text)),((($1->>4)::text)),((($1->>5)::text)),((($1->>6)::text)),((($1->>7)::text)),((($1->>8)::text)),((($1->>9)::text)),((($1->>10)::text)),((($1->>11)::text)),((($1->>12)::text)),((($1->>13)::text)),((($1->>14)::text)),((($1->>15)::text)),((($1->>16)::text)),((($1->>17)::text)),((($1->>18)::text)),((($1->>19)::text)),((($1->>20)::text)),((($1->>21)::text)),((($1->>22)::text)),((($1->>23)::text)),((($1->>24)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>25)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>26)::text),user_id,(($1->>27)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>28)::text))<=(($1->>29)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('0a86422df582152d0fc534653b6c9d98f35658331efc643b6372eff7be7a7205', 6, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.parent_id=(($1->>1)::bigint) AND e.status='approved' AND (e.parent_id IS NULL OR EXISTS
  (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) AND e.topic NOT IN ((($1->>2)::text),(($1->>3)::text),(($1->>4)::text)) AND e.topic=(($1->>5)::text) ORDER BY e.id DESC LIMIT 21$dc_command$),
('0aa07ad427d223133829997975ffbd295941f4617149d81807fca73ab7db9922', 13, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::text),(($1->>7)::text),(($1->>8)::text),(($1->>9)::text),(($1->>10)::text),(($1->>11)::text),(($1->>12)::text))$dc_command$),
('0bdc5560d42733b6cd55226791d69f109a8611129529a8c5193170e6d0402c4e', 1, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.author_id=(($1->>0)::text) AND (e.parent_id IS NULL OR EXISTS (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) ORDER BY e.id DESC LIMIT 21$dc_command$),
('0c2c8af84e3529795c7253e2aa63b0a7f375e612f21d6265028dfcefe570f4c4', 7, true, true, $dc_command$SELECT conversation_id,id,created_at,kind,question,metadata,answer
    FROM dc_ai_turns WHERE created_at>=(($1->>0)::bigint) AND created_at<(($1->>1)::bigint) AND
    (created_at<(($1->>2)::bigint) OR (created_at=(($1->>3)::bigint) AND (conversation_id<(($1->>4)::text) OR (conversation_id=(($1->>5)::text) AND id<(($1->>6)::text)))))
    ORDER BY created_at DESC,conversation_id DESC,id DESC LIMIT 4$dc_command$),
('0ee96fe8b5caa5efd3a4ff7ce19d09416a121316a0d74a0aed28a058b914b52d', 6, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.parent_id=(($1->>1)::bigint) AND e.status='approved' AND (e.parent_id IS NULL OR EXISTS
  (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) AND e.topic NOT IN ((($1->>2)::text),(($1->>3)::text),(($1->>4)::text)) AND e.id<(($1->>5)::bigint) ORDER BY e.id DESC LIMIT 21$dc_command$),
('10d7e7cb75d58dda0e93a1d39d2b046921b521147c050e5c29d37c2d68d2b1de', 3, true, true, $dc_command$SELECT f.state,f.retest,s.snapshot FROM dc_search_feedback f JOIN dc_search_records s ON f.search_id=s.id
    WHERE f.search_id=(($1->>0)::text) AND f.item_id=(($1->>1)::text) AND f.revision=(($1->>2)::integer)$dc_command$),
('12dea60dccb0713ab623eadc115c80f093f2f47372a45a2b12b47e824707eadf', 4, false, false, $dc_command$INSERT INTO dc_square_reports(entry_id,user_id,reason,created_at) VALUES((($1->>0)::bigint),(($1->>1)::text),(($1->>2)::text),(($1->>3)::bigint)) ON CONFLICT DO NOTHING$dc_command$),
('142a78d524e3f71b98b25ca951c37bad4b067dbad619fba123bcd8e407f37fb2', 2, true, true, $dc_command$SELECT t.id,t.kind,t.question,t.answer,t.metadata,t.created_at FROM dc_ai_turns t JOIN dc_ai_conversations c ON c.id=t.conversation_id
        WHERE c.id=(($1->>0)::text) AND c.owner_key=(($1->>1)::text) ORDER BY t.created_at,t.id$dc_command$),
('14a05eb4e07dfb10665c09e702dfd648fd9ab21c84b9b49ca4e7e1ff19d91e34', 29, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text)),((($1->>4)::text)),((($1->>5)::text)),((($1->>6)::text)),((($1->>7)::text)),((($1->>8)::text)),((($1->>9)::text)),((($1->>10)::text)),((($1->>11)::text)),((($1->>12)::text)),((($1->>13)::text)),((($1->>14)::text)),((($1->>15)::text)),((($1->>16)::text)),((($1->>17)::text)),((($1->>18)::text)),((($1->>19)::text)),((($1->>20)::text)),((($1->>21)::text)),((($1->>22)::text)),((($1->>23)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>24)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>25)::text),user_id,(($1->>26)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>27)::text))<=(($1->>28)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('15e231bd117224fa69fdf4f66caf32f61065dc415151e8945a3c8b868c106dbc', 23, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::text),(($1->>7)::text),(($1->>8)::text),(($1->>9)::text),(($1->>10)::text),(($1->>11)::text),(($1->>12)::text),(($1->>13)::text),(($1->>14)::text),(($1->>15)::text),(($1->>16)::text),(($1->>17)::text),(($1->>18)::text),(($1->>19)::text),(($1->>20)::text),(($1->>21)::text),(($1->>22)::text))$dc_command$),
('1761d41729ae39dd0e021b39d10adbc9742eff05e48cb5ded93db3f2f988d179', 22, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::text),(($1->>7)::text),(($1->>8)::text),(($1->>9)::text),(($1->>10)::text),(($1->>11)::text),(($1->>12)::text),(($1->>13)::text),(($1->>14)::text),(($1->>15)::text),(($1->>16)::text),(($1->>17)::text),(($1->>18)::text),(($1->>19)::text),(($1->>20)::text),(($1->>21)::text))$dc_command$),
('178e68e67a6346078f51b39c1d16f30a2bf3f243c1ec1204921a3b86e44bd286', 8, false, false, $dc_command$INSERT INTO dc_oauth_flows (state_hash, provider, verifier, nonce, next, origin, expires_at, android_challenge) VALUES ((($1->>0)::text),(($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::bigint),(($1->>7)::text))$dc_command$),
('18c8f8020da09de4a9735a06c6f573e9b852c1c3ff9e804ca4c41b294ad99165', 3, true, true, $dc_command$SELECT topic,MAX(id) AS latest FROM dc_square_entries
    WHERE parent_id IS NULL AND status='approved' AND topic NOT IN ((($1->>0)::text),(($1->>1)::text),(($1->>2)::text)) GROUP BY topic
    ORDER BY latest DESC LIMIT 100$dc_command$),
('1b3abbe1d19f04dcbd20a9306f93d10d2a4952330eddbed13c69b161a64aabf7', 2, true, true, $dc_command$SELECT
      (SELECT COUNT(*) FROM dc_password_accounts) AS accounts,
      (SELECT COUNT(*) FROM social_profiles) AS profiles,
      (SELECT COUNT(*) FROM social_chats) AS chats,
      (SELECT COUNT(*) FROM dc_square_entries WHERE parent_id IS NULL AND status='approved') AS posts,
      (SELECT COUNT(*) FROM dc_ai_events WHERE created_at >= (($1->>0)::bigint) AND created_at < (($1->>1)::bigint)) AS ai_today$dc_command$),
('1c5cf0019dc0ed36dcbe91bb50a901427f5c1b51b72a9b771f8eafa1a8bbf2ed', 6, false, false, $dc_command$INSERT INTO dc_search_feedback(search_id,item_id,rating,reason,note,updated_at)
    VALUES((($1->>0)::text),(($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::bigint)) ON CONFLICT(search_id,item_id) DO UPDATE SET
    rating=excluded.rating,reason=excluded.reason,note=excluded.note,updated_at=excluded.updated_at,
    state='pending',assignee=NULL,retest=NULL,revision=dc_search_feedback.revision+1
    WHERE dc_search_feedback.rating<>excluded.rating OR dc_search_feedback.reason<>excluded.reason OR dc_search_feedback.note<>excluded.note$dc_command$),
('1da391869481b3cd45b6c4788d277cd8bade2fb11547d3dc781070d65f1f8c74', 4, true, true, $dc_command$SELECT c.id,c.kind,
  CASE WHEN c.kind='direct' THEN COALESCE((SELECT p.name FROM social_chat_members m
    JOIN social_profiles p ON p.id=m.user_id WHERE m.chat_id=c.id AND m.user_id!=mine.user_id LIMIT 1),'私聊')
    ELSE c.name END AS name,
  c.owner_id AS "ownerId",c.updated_at AS "updatedAt",
  COALESCE((SELECT message.text FROM social_messages message WHERE message.chat_id=c.id ORDER BY message.id DESC LIMIT 1),'') AS "lastText",
  COALESCE((SELECT message.id FROM social_messages message WHERE message.chat_id=c.id AND message.author_id!=mine.user_id ORDER BY message.id DESC LIMIT 1),0) AS "lastIncomingMessageId",
  (SELECT COUNT(*) FROM social_chat_members m WHERE m.chat_id=c.id) AS "memberCount"
  FROM social_chat_members mine JOIN social_chats c ON c.id=mine.chat_id WHERE mine.user_id=(($1->>0)::text)
    AND (c.updated_at<(($1->>1)::bigint) OR (c.updated_at=(($1->>2)::bigint) AND c.id<(($1->>3)::text))) ORDER BY c.updated_at DESC,c.id DESC LIMIT 51$dc_command$),
('1ebcaedfd31c3ce2fee001cdea09e74f7f26bba1ab60636291a1c1625f736268', 7, false, false, $dc_command$UPDATE dc_search_feedback SET state=(($1->>0)::text),assignee=(($1->>1)::text),retest=(($1->>2)::text),updated_at=(($1->>3)::bigint),revision=revision+1
    WHERE search_id=(($1->>4)::text) AND item_id=(($1->>5)::text) AND revision=(($1->>6)::integer)$dc_command$),
('2062da9df29f820f3e5f72ade910eb5e821d4772bd54d21ea623827fb7299919', 4, true, false, $dc_command$DELETE FROM dc_oauth_flows
    WHERE state_hash=(($1->>0)::text) AND provider=(($1->>1)::text) AND origin=(($1->>2)::text) AND expires_at>(($1->>3)::bigint)
    RETURNING verifier, nonce, next, android_challenge$dc_command$),
('2223194928406f480f19e45cec0dbe42b8e9c145f36faa59c41731e8927d82ab', 2, true, true, $dc_command$SELECT created_at,kind,question,metadata,answer FROM dc_ai_turns
    WHERE conversation_id=(($1->>0)::text) AND id=(($1->>1)::text)$dc_command$),
('2427b92a6fbe05afada658480c954d7e1bbd907fd858078db78a6f69c9a4a070', 3, true, true, $dc_command$SELECT id,name FROM social_profiles WHERE id!=(($1->>0)::text)
    AND ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>1)::integer) AND substr(auth_id,1,6)<>'guest:') AND name_key LIKE (($1->>2)::text) ESCAPE '\' ORDER BY name_key LIMIT 20$dc_command$),
('261095951023ad1422259af6b4ee615be82159a52b964be65ba663d55c34251b', 22, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text)),((($1->>4)::text)),((($1->>5)::text)),((($1->>6)::text)),((($1->>7)::text)),((($1->>8)::text)),((($1->>9)::text)),((($1->>10)::text)),((($1->>11)::text)),((($1->>12)::text)),((($1->>13)::text)),((($1->>14)::text)),((($1->>15)::text)),((($1->>16)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>17)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>18)::text),user_id,(($1->>19)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>20)::text))<=(($1->>21)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('270ebbfbcdfb8167fc63fc288a470edb3287e1b9d010d1f189fcec53c0070c05', 6, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.parent_id IS NULL AND e.status='approved' AND (e.parent_id IS NULL OR EXISTS
  (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) AND e.topic NOT IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text)) AND e.topic=(($1->>4)::text) AND e.id<(($1->>5)::bigint) ORDER BY e.id DESC LIMIT 21$dc_command$),
('288ba781a14968013e8886a05c7e9b3d92d611f61dc24104577ef4adec602a85', 15, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::text),(($1->>7)::text),(($1->>8)::text),(($1->>9)::text),(($1->>10)::text),(($1->>11)::text),(($1->>12)::text),(($1->>13)::text),(($1->>14)::text))$dc_command$),
('28e1385d6a8a353c1f63689dab3b9cad513e51d95e29221ae6b568a54a581a6e', 9, false, false, $dc_command$INSERT INTO dc_ai_turns(conversation_id,id,kind,question,answer,metadata,created_at)
      SELECT c.id,(($1->>0)::text),(($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::bigint) FROM dc_ai_conversations c WHERE c.id=(($1->>6)::text) AND c.owner_key=(($1->>7)::text)
      AND (SELECT COUNT(*) FROM dc_ai_turns t WHERE t.conversation_id=c.id)<(($1->>8)::bigint)
      ON CONFLICT(conversation_id,id) DO NOTHING$dc_command$),
('2cb10b2503318f9d03a39b8882909d0c179c30f43f63b9b119833c7aa5042709', 2, true, true, $dc_command$SELECT id,title,updated_at AS "updatedAt" FROM dc_ai_conversations
        WHERE owner_key=(($1->>0)::text) ORDER BY updated_at DESC,id LIMIT 101 OFFSET (($1->>1)::bigint)$dc_command$),
('2f933c9171abec6f923c456e30df7f41d8e8bbc87c9ea0eac63744ee339f97d4', 16, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text)),((($1->>4)::text)),((($1->>5)::text)),((($1->>6)::text)),((($1->>7)::text)),((($1->>8)::text)),((($1->>9)::text)),((($1->>10)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>11)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>12)::text),user_id,(($1->>13)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>14)::text))<=(($1->>15)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('30f8c99500e8a84ded5d95b5a877f1b714dc089b2673d1a896767bfac596d965', 0, false, false, $dc_command$UPDATE dc_square_entries AS e SET status='approved' WHERE e.status='pending'
    AND NOT EXISTS(SELECT 1 FROM dc_square_reports r WHERE r.entry_id=e.id)
    AND (e.parent_id IS NULL OR EXISTS(
      SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.parent_id IS NULL
      AND (parent.status='approved' OR (parent.status='pending' AND
        NOT EXISTS(SELECT 1 FROM dc_square_reports r WHERE r.entry_id=parent.id)))))$dc_command$),
('337dbf83bfda8f6cc9e9b71b5639aaee71e9b32aa10e4197f48ff27ff7431e48', 1, true, true, $dc_command$SELECT COUNT(*) AS calls, SUM(CASE WHEN result='ok' THEN 1 ELSE 0 END) AS good, ROUND(AVG(latency_ms)) AS ms,
      SUM(input_tokens) AS input, SUM(output_tokens) AS output, SUM(upper_usd_micros) AS micros,
      COUNT(upper_usd_micros) AS priced FROM dc_ai_events WHERE created_at>=(($1->>0)::bigint)$dc_command$),
('342066d4b725d3fb533c59ef8257268a50c97d1de6e875d401347cded70d4578', 1, true, true, $dc_command$SELECT id,parent_id,created_at,snapshot FROM dc_search_records WHERE id=(($1->>0)::text)$dc_command$),
('35f131fb5d316c0435fd0e41cb9f93c56bef70a24cfc8ff2efd6e88396474fae', 2, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.author_id=(($1->>0)::text) AND (e.parent_id IS NULL OR EXISTS (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) AND e.topic=(($1->>1)::text) ORDER BY e.id DESC LIMIT 21$dc_command$),
('3a6204852cae8a919a31360cfb4733ce19f923e006e28304e9ade1b1d84b1f11', 0, true, true, $dc_command$SELECT created_at,model,result,latency_ms FROM dc_ai_events ORDER BY id DESC LIMIT 8$dc_command$),
('3af9404815f04bdc5f6886543a13ace1ca77e112ea8b1b9b3130df29a84a805e', 5, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text))$dc_command$),
('3bb7676907579bd00bc46056e71e8d35ad6aedd941e673b358da9a76ec194421', 1, true, true, $dc_command$SELECT e.id,e.parent_id FROM dc_square_entries e WHERE e.id=(($1->>0)::bigint) AND e.status='approved' AND (e.parent_id IS NULL OR EXISTS
  (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved'))$dc_command$),
('3ddfb00a95b096f01e896cc76026e5a53fb930baa3add3a753534148b2c707b8', 2, true, true, $dc_command$SELECT 1 AS found FROM social_posts p
      JOIN social_profiles a ON a.id=p.author_id WHERE p.id=(($1->>0)::bigint) AND ((CASE WHEN substr(a.auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>1)::integer) AND substr(a.auth_id,1,6)<>'guest:')$dc_command$),
('40198c7d5cc6529d37cb4d7b8a8fe7b0356d64f856f360db99e23a53ee35afc6', 27, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text)),((($1->>4)::text)),((($1->>5)::text)),((($1->>6)::text)),((($1->>7)::text)),((($1->>8)::text)),((($1->>9)::text)),((($1->>10)::text)),((($1->>11)::text)),((($1->>12)::text)),((($1->>13)::text)),((($1->>14)::text)),((($1->>15)::text)),((($1->>16)::text)),((($1->>17)::text)),((($1->>18)::text)),((($1->>19)::text)),((($1->>20)::text)),((($1->>21)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>22)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>23)::text),user_id,(($1->>24)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>25)::text))<=(($1->>26)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('44230207e950d32193bddf5e0ecd757133187d555195a3e6469f37688f09a2e2', 2, false, false, $dc_command$DELETE FROM social_likes WHERE post_id=(($1->>0)::bigint) AND user_id=(($1->>1)::text)$dc_command$),
('44745b967de05295c17b72fb7bce48a59992f7e7179141e719e8ba01ac0ffc02', 1, false, false, $dc_command$DELETE FROM dc_square_reports WHERE entry_id=(($1->>0)::bigint)$dc_command$),
('4761db251c9cb371c44608abf8fa38d6730cf5a66844e43581b26ce72fe49087', 21, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text)),((($1->>4)::text)),((($1->>5)::text)),((($1->>6)::text)),((($1->>7)::text)),((($1->>8)::text)),((($1->>9)::text)),((($1->>10)::text)),((($1->>11)::text)),((($1->>12)::text)),((($1->>13)::text)),((($1->>14)::text)),((($1->>15)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>16)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>17)::text),user_id,(($1->>18)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>19)::text))<=(($1->>20)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('47ced9096364600540fb6ee42510aa096e915905bb03be94239f8c4a32865f0a', 5, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.author_id=(($1->>0)::text) AND (e.parent_id IS NULL OR EXISTS (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) AND e.topic NOT IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text)) AND e.id<(($1->>4)::bigint) ORDER BY e.id DESC LIMIT 21$dc_command$),
('48b22dccbb4f83afabb93f5233b6f6beb0acbf5c256a3caa1933d2a4cf1ebb97', 3, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.parent_id=(($1->>1)::bigint) AND e.status='approved' AND (e.parent_id IS NULL OR EXISTS
  (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) AND e.topic=(($1->>2)::text) ORDER BY e.id DESC LIMIT 21$dc_command$),
('4dc23049cb67b059f9f7cc330c2c8fee8aaf64ef5ba63b318a4e8fd6097b002e', 28, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::text),(($1->>7)::text),(($1->>8)::text),(($1->>9)::text),(($1->>10)::text),(($1->>11)::text),(($1->>12)::text),(($1->>13)::text),(($1->>14)::text),(($1->>15)::text),(($1->>16)::text),(($1->>17)::text),(($1->>18)::text),(($1->>19)::text),(($1->>20)::text),(($1->>21)::text),(($1->>22)::text),(($1->>23)::text),(($1->>24)::text),(($1->>25)::text),(($1->>26)::text),(($1->>27)::text))$dc_command$),
('507491d66369024707bb469aea523ca78330a3430a0d13e3e37f15cec9b928c5', 29, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::text),(($1->>7)::text),(($1->>8)::text),(($1->>9)::text),(($1->>10)::text),(($1->>11)::text),(($1->>12)::text),(($1->>13)::text),(($1->>14)::text),(($1->>15)::text),(($1->>16)::text),(($1->>17)::text),(($1->>18)::text),(($1->>19)::text),(($1->>20)::text),(($1->>21)::text),(($1->>22)::text),(($1->>23)::text),(($1->>24)::text),(($1->>25)::text),(($1->>26)::text),(($1->>27)::text),(($1->>28)::text))$dc_command$),
('50c2eb6b97df15cae361772ce4906692f64cd05c31757fbaed4949550400be21', 19, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text)),((($1->>4)::text)),((($1->>5)::text)),((($1->>6)::text)),((($1->>7)::text)),((($1->>8)::text)),((($1->>9)::text)),((($1->>10)::text)),((($1->>11)::text)),((($1->>12)::text)),((($1->>13)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>14)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>15)::text),user_id,(($1->>16)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>17)::text))<=(($1->>18)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('531bf5f3ae1a666d223b6e1006baf6653163bb9665cb25ea367bd37f8594ffa0', 1, false, false, $dc_command$DELETE FROM dc_password_attempts WHERE expires_at<=(($1->>0)::bigint)$dc_command$),
('539b2275e1ba4ee341c786f945d9c5a347426afadfb2cd047cfe4780dd579fba', 6, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text))$dc_command$),
('53ca57fe091eeaa3e467e1ec98b1c924a672d00bba3145d1ec2f11e887584e4a', 10, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::text),(($1->>7)::text),(($1->>8)::text),(($1->>9)::text))$dc_command$),
('554d06dea3eb26f445c7a5bb4ffc26d627a810582eea4022c0d25b0f2f028dd2', 2, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.author_id=(($1->>0)::text) AND (e.parent_id IS NULL OR EXISTS (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) AND e.id<(($1->>1)::bigint) ORDER BY e.id DESC LIMIT 21$dc_command$),
('57493c685e3c79134c38cde5423effa1769f3d79f9c2acc897a8b7461a944ec0', 7, true, false, $dc_command$INSERT INTO social_comments (post_id,author_id,text,created_at)
    SELECT (($1->>0)::bigint),(($1->>1)::text),(($1->>2)::text),(($1->>3)::bigint) WHERE (SELECT COUNT(*) FROM social_comments WHERE author_id=(($1->>4)::text) AND created_at>=(($1->>5)::bigint))<20
      AND EXISTS(SELECT 1 FROM social_posts WHERE id=(($1->>6)::bigint))
    RETURNING id,text,author_id AS "authorId",created_at AS "createdAt"$dc_command$),
('57ac4033500b9849b7e29ea4d56bd31dbaf5bfbb2bfa0ddbcca39b5219505c65', 30, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::text),(($1->>7)::text),(($1->>8)::text),(($1->>9)::text),(($1->>10)::text),(($1->>11)::text),(($1->>12)::text),(($1->>13)::text),(($1->>14)::text),(($1->>15)::text),(($1->>16)::text),(($1->>17)::text),(($1->>18)::text),(($1->>19)::text),(($1->>20)::text),(($1->>21)::text),(($1->>22)::text),(($1->>23)::text),(($1->>24)::text),(($1->>25)::text),(($1->>26)::text),(($1->>27)::text),(($1->>28)::text),(($1->>29)::text))$dc_command$),
('57e93e73a809ed154fcb96b4522ad204da222e0a64288c749abec4acd82188a9', 2, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.parent_id IS NULL AND e.status='approved' AND (e.parent_id IS NULL OR EXISTS
  (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) AND e.id<(($1->>1)::bigint) ORDER BY e.id DESC LIMIT 21$dc_command$),
('59202d1ef4fe98939239ad310cdc6065cb1c849ba32decaf11a9eb19c0e52f41', 1, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.parent_id IS NULL AND e.status='approved' AND (e.parent_id IS NULL OR EXISTS
  (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) ORDER BY e.id DESC LIMIT 21$dc_command$),
('5a7d951a5f507d5d8e4e3e6fb80c101271f6c53a8098e483bcec9459feb1ce60', 9, true, false, $dc_command$INSERT INTO dc_square_entries(parent_id,author_id,topic,body,created_at,status)
    SELECT (($1->>0)::bigint),(($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::bigint),'approved' WHERE (SELECT COUNT(*) FROM dc_square_entries WHERE author_id=(($1->>5)::text) AND created_at>(($1->>6)::bigint))<12
    AND (CAST((($1->>7)::bigint) AS BIGINT) IS NULL OR EXISTS(SELECT 1 FROM dc_square_entries WHERE id=(($1->>8)::bigint) AND parent_id IS NULL AND status='approved')) RETURNING id$dc_command$),
('5aa2dfd59f66af50fc3f57b10a024e63ae55442bc481cf856141df4def90401b', 2, true, true, $dc_command$SELECT m.id,m.text,m.author_id AS "authorId",p.name AS "authorName",m.created_at AS "createdAt"
      FROM social_messages m JOIN social_profiles p ON p.id=m.author_id WHERE m.chat_id=(($1->>0)::text) AND m.id>(($1->>1)::bigint)
      ORDER BY m.id ASC LIMIT 51$dc_command$),
('5b3eca6ce38c492fb0fe05f7cd7904c73a1e3578a60bb7d9d97f7d3e0c492663', 8, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::text),(($1->>7)::text))$dc_command$),
('5e3a323ef8f856f1ae4cfa959ae954c608fef466ec29cddfd307e95a0d6e775d', 18, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text)),((($1->>4)::text)),((($1->>5)::text)),((($1->>6)::text)),((($1->>7)::text)),((($1->>8)::text)),((($1->>9)::text)),((($1->>10)::text)),((($1->>11)::text)),((($1->>12)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>13)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>14)::text),user_id,(($1->>15)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>16)::text))<=(($1->>17)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('6191573e9146a2fe558c55b3941ee010e89a1534b4ded42a59294648f2625828', 2, true, true, $dc_command$SELECT id,name FROM social_profiles WHERE auth_id=(($1->>0)::text) AND created_at>(($1->>1)::bigint)$dc_command$),
('629ad8af5df5db2f52e906a288b7da3c55760f92b59b41cc2b8400c2a258cc18', 9, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::text),(($1->>7)::text),(($1->>8)::text))$dc_command$),
('631f058f1b6aa24b1329f6c71a3f65edc59d442e377d5811fe2e7f71c9086728', 10, true, false, $dc_command$INSERT INTO dc_campus_feedback(dish_id,dish_name,place,kind,message,user_id,created_at)
    SELECT (($1->>0)::text),(($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::bigint) WHERE
    (SELECT COUNT(*) FROM dc_campus_feedback WHERE user_id IS NOT DISTINCT FROM (($1->>7)::text) AND created_at>(($1->>8)::bigint)) < (($1->>9)::bigint) RETURNING id$dc_command$),
('633cc37d1c8a405ac12b94ed11e47c8207ac22cccde596f17087fbea660b9412', 3, false, false, $dc_command$INSERT INTO social_likes(post_id,user_id,created_at) SELECT id,(($1->>0)::text),(($1->>1)::bigint) FROM social_posts WHERE id=(($1->>2)::bigint)
      ON CONFLICT(post_id,user_id) DO NOTHING$dc_command$),
('6345fee9310b7d12d00f9035527dd37728d8a396270f5cfeb34f4308071e4aa8', 7, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.parent_id=(($1->>1)::bigint) AND e.status='approved' AND (e.parent_id IS NULL OR EXISTS
  (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) AND e.topic NOT IN ((($1->>2)::text),(($1->>3)::text),(($1->>4)::text)) AND e.topic=(($1->>5)::text) AND e.id<(($1->>6)::bigint) ORDER BY e.id DESC LIMIT 21$dc_command$),
('645d97604a71072b998553577e865d16be957182a784819a0054f6b024dc35a3', 2, true, true, $dc_command$SELECT c.id,c.kind,
  CASE WHEN c.kind='direct' THEN COALESCE((SELECT p.name FROM social_chat_members m
    JOIN social_profiles p ON p.id=m.user_id WHERE m.chat_id=c.id AND m.user_id!=mine.user_id LIMIT 1),'私聊')
    ELSE c.name END AS name,
  c.owner_id AS "ownerId",c.updated_at AS "updatedAt",
  COALESCE((SELECT message.text FROM social_messages message WHERE message.chat_id=c.id ORDER BY message.id DESC LIMIT 1),'') AS "lastText",
  COALESCE((SELECT message.id FROM social_messages message WHERE message.chat_id=c.id AND message.author_id!=mine.user_id ORDER BY message.id DESC LIMIT 1),0) AS "lastIncomingMessageId",
  (SELECT COUNT(*) FROM social_chat_members m WHERE m.chat_id=c.id) AS "memberCount"
  FROM social_chat_members mine JOIN social_chats c ON c.id=mine.chat_id WHERE mine.user_id=(($1->>0)::text) AND c.id=(($1->>1)::text)$dc_command$),
('65558194e4bc6f14ef3b720abea3699a34b5768ff98f803cd8595d78d2356f61', 7, false, false, $dc_command$INSERT INTO dc_ai_events (created_at,model,result,latency_ms,input_tokens,output_tokens,upper_usd_micros) VALUES((($1->>0)::bigint),(($1->>1)::text),(($1->>2)::text),(($1->>3)::integer),(($1->>4)::integer),(($1->>5)::integer),(($1->>6)::bigint))$dc_command$),
('656de5e0c0c32f957e57bb801cee936b9ce70910d9b77ad1ce55318dd9821bf9', 5, true, false, $dc_command$INSERT INTO dc_password_accounts (username,account_id,salt,password_hash,created_at)
        VALUES ((($1->>0)::text),(($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::bigint)) ON CONFLICT(username) DO NOTHING RETURNING account_id$dc_command$),
('660e27f6b8814fd0fb5b65baeb4a18a2f4567e2d972b907d5c440d77cc8643c3', 5, false, false, $dc_command$INSERT INTO dc_ai_conversations(id,owner_key,title,created_at,updated_at) VALUES((($1->>0)::text),(($1->>1)::text),(($1->>2)::text),(($1->>3)::bigint),(($1->>4)::bigint))
      ON CONFLICT(id) DO NOTHING$dc_command$),
('66bd7b58605dbe9428179947d0bb1a7aafd75de31410236ddc163f3df45509b4', 3, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.parent_id=(($1->>1)::bigint) AND e.status='approved' AND (e.parent_id IS NULL OR EXISTS
  (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) AND e.id<(($1->>2)::bigint) ORDER BY e.id DESC LIMIT 21$dc_command$),
('6ab080b745f169d53c87af8211e0a960f9779193924fc5688ce3f31b9f37feed', 3, true, true, $dc_command$SELECT p.id,p.text,p.author_id AS "authorId",a.name AS "authorName",p.created_at AS "createdAt",
  (SELECT COUNT(*) FROM social_likes l WHERE l.post_id=p.id) AS "likeCount",
  EXISTS(SELECT 1 FROM social_likes l WHERE l.post_id=p.id AND l.user_id=(($1->>0)::text)) AS liked,
  (SELECT COUNT(*) FROM social_comments c WHERE c.post_id=p.id) AS "commentCount"
  FROM social_posts p JOIN social_profiles a ON a.id=p.author_id WHERE ((CASE WHEN substr(a.auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>1)::integer) AND substr(a.auth_id,1,6)<>'guest:') AND p.id<(($1->>2)::bigint)
      ORDER BY p.id DESC LIMIT 26$dc_command$),
('6bfd1f6155eee5d54a242b5a3e1a007f247713b689af9158deea03b2f3f8ca18', 3, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.author_id=(($1->>0)::text) AND (e.parent_id IS NULL OR EXISTS (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) AND e.topic=(($1->>1)::text) AND e.id<(($1->>2)::bigint) ORDER BY e.id DESC LIMIT 21$dc_command$),
('6d12b1e236bdb5403ddb23f8d76f0ce0a1a05ddabcbe63008591788034e039fa', 23, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text)),((($1->>4)::text)),((($1->>5)::text)),((($1->>6)::text)),((($1->>7)::text)),((($1->>8)::text)),((($1->>9)::text)),((($1->>10)::text)),((($1->>11)::text)),((($1->>12)::text)),((($1->>13)::text)),((($1->>14)::text)),((($1->>15)::text)),((($1->>16)::text)),((($1->>17)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>18)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>19)::text),user_id,(($1->>20)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>21)::text))<=(($1->>22)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('6e4925f6b187e89914229995a2f95cd4f7736d58591594ae99736b2064ff2aea', 5, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.parent_id=(($1->>1)::bigint) AND e.status='approved' AND (e.parent_id IS NULL OR EXISTS
  (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) AND e.topic NOT IN ((($1->>2)::text),(($1->>3)::text),(($1->>4)::text)) ORDER BY e.id DESC LIMIT 21$dc_command$),
('6e696f7be6f6131517448802dd32d31dd37f09e636d1a77f2dbc9b7e3eac31b4', 33, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text)),((($1->>4)::text)),((($1->>5)::text)),((($1->>6)::text)),((($1->>7)::text)),((($1->>8)::text)),((($1->>9)::text)),((($1->>10)::text)),((($1->>11)::text)),((($1->>12)::text)),((($1->>13)::text)),((($1->>14)::text)),((($1->>15)::text)),((($1->>16)::text)),((($1->>17)::text)),((($1->>18)::text)),((($1->>19)::text)),((($1->>20)::text)),((($1->>21)::text)),((($1->>22)::text)),((($1->>23)::text)),((($1->>24)::text)),((($1->>25)::text)),((($1->>26)::text)),((($1->>27)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>28)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>29)::text),user_id,(($1->>30)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>31)::text))<=(($1->>32)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('6f72f5a1af55284534b84938cbe1d74efc8df64431fa3b1c770bb68d5a046ad6', 3, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text))$dc_command$),
('70123b15a22bb21ff713b534b94beb0a5907078c468021a35e54481d6a5e664d', 0, true, true, $dc_command$SELECT e.id,e.body,e.topic,e.status,p.name,
      (SELECT STRING_AGG(DISTINCT reason, ',') FROM dc_square_reports WHERE entry_id=e.id) AS reports
      FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id
      WHERE e.status IN ('approved','pending') AND EXISTS(SELECT 1 FROM dc_square_reports WHERE entry_id=e.id)
      ORDER BY e.created_at LIMIT 40$dc_command$),
('7065e9d69c8a3166421be9eff16895f852b98f15ad5fd4878eae9a6dd10d21ad', 10, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text)),((($1->>4)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>5)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>6)::text),user_id,(($1->>7)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>8)::text))<=(($1->>9)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('7256669630c0bf309561061c45f18074532012f8b186e7d2b47a89fb3e5cf8fd', 17, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text)),((($1->>4)::text)),((($1->>5)::text)),((($1->>6)::text)),((($1->>7)::text)),((($1->>8)::text)),((($1->>9)::text)),((($1->>10)::text)),((($1->>11)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>12)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>13)::text),user_id,(($1->>14)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>15)::text))<=(($1->>16)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('7417c3eb02e91268402e016604cbdb019a0cfc8ba8777de206820154a451ac3e', 26, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::text),(($1->>7)::text),(($1->>8)::text),(($1->>9)::text),(($1->>10)::text),(($1->>11)::text),(($1->>12)::text),(($1->>13)::text),(($1->>14)::text),(($1->>15)::text),(($1->>16)::text),(($1->>17)::text),(($1->>18)::text),(($1->>19)::text),(($1->>20)::text),(($1->>21)::text),(($1->>22)::text),(($1->>23)::text),(($1->>24)::text),(($1->>25)::text))$dc_command$),
('75d1b3bbb55dbf542d2674db26061d2c48b57c5d53d76b73c988744b876d7b09', 2, true, true, $dc_command$SELECT snapshot FROM dc_search_records WHERE id=(($1->>0)::text) AND session_hash=(($1->>1)::text)$dc_command$),
('776de3bbee6ecead64477ccda03d0d6213e653a1337719da8b0d9e14c1ae5d42', 3, true, true, $dc_command$SELECT s.id,s.created_at,s.mode,s.outcome,(s.snapshot::jsonb)->>'query' AS query,
      (SELECT COUNT(*) FROM dc_search_feedback f WHERE f.search_id=s.id) AS feedback
      FROM dc_search_records s WHERE (($1->>0)::text)='' OR EXISTS(SELECT 1 FROM dc_search_feedback b WHERE b.search_id=s.id AND b.state=(($1->>1)::text))
      ORDER BY created_at DESC,id DESC LIMIT 31 OFFSET (($1->>2)::bigint)$dc_command$),
('782f3987933c9a141121e3068801d825d7feaa69b5400c93da18c263a12c4e71', 12, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::text),(($1->>7)::text),(($1->>8)::text),(($1->>9)::text),(($1->>10)::text),(($1->>11)::text))$dc_command$),
('791de136ed2cfacf456b230143454037b6d88fcf94282af27b0536b169ba3e05', 4, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.parent_id IS NULL AND e.status='approved' AND (e.parent_id IS NULL OR EXISTS
  (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) AND EXISTS (SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AND e.topic NOT IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text)) ORDER BY e.id DESC LIMIT 21$dc_command$),
('7a566442c536092f7cc676f36e82da1afefe3b89ed3833785c17105f5530553a', 12, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text)),((($1->>4)::text)),((($1->>5)::text)),((($1->>6)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>7)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>8)::text),user_id,(($1->>9)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>10)::text))<=(($1->>11)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('7acf9c60ecd2e9a38b695f8994b737b1989cb0cec3b6352043d64cfc0ff9b03d', 2, true, true, $dc_command$SELECT id,title,updated_at AS "updatedAt" FROM dc_ai_conversations WHERE id=(($1->>0)::text) AND owner_key=(($1->>1)::text)$dc_command$),
('7b8320f800a88932217fae99a537d4300d2a5369ca4062adeb8a29557bf73be1', 25, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text)),((($1->>4)::text)),((($1->>5)::text)),((($1->>6)::text)),((($1->>7)::text)),((($1->>8)::text)),((($1->>9)::text)),((($1->>10)::text)),((($1->>11)::text)),((($1->>12)::text)),((($1->>13)::text)),((($1->>14)::text)),((($1->>15)::text)),((($1->>16)::text)),((($1->>17)::text)),((($1->>18)::text)),((($1->>19)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>20)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>21)::text),user_id,(($1->>22)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>23)::text))<=(($1->>24)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('7cbd403ab6da7200f5bf0e58566e865231a61f2a421d12082b112bf2114ae9ea', 26, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text)),((($1->>4)::text)),((($1->>5)::text)),((($1->>6)::text)),((($1->>7)::text)),((($1->>8)::text)),((($1->>9)::text)),((($1->>10)::text)),((($1->>11)::text)),((($1->>12)::text)),((($1->>13)::text)),((($1->>14)::text)),((($1->>15)::text)),((($1->>16)::text)),((($1->>17)::text)),((($1->>18)::text)),((($1->>19)::text)),((($1->>20)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>21)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>22)::text),user_id,(($1->>23)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>24)::text))<=(($1->>25)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('7cd2b503a26dbda6e0accc1f61fd9f3c7577786b7f7afa9be62843bdb6c9b9f0', 9, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>4)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>5)::text),user_id,(($1->>6)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>7)::text))<=(($1->>8)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('7e892cbd445b172f6851bcae12aff28624d334033ed09917908b1623154ed239', 3, false, false, $dc_command$INSERT INTO dc_sessions (token_hash, account_id, expires_at) VALUES ((($1->>0)::text),(($1->>1)::text),(($1->>2)::bigint))$dc_command$),
('81d7e007f6fe6e14bc601e9c809491eb1c1000d8345e5e3d07244ee9806d8d2c', 2, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.parent_id IS NULL AND e.status='approved' AND (e.parent_id IS NULL OR EXISTS
  (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) AND EXISTS (SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AND e.id<(($1->>1)::bigint) ORDER BY e.id DESC LIMIT 21$dc_command$),
('822cac87be9d888d670071f1771ab5c90931ef833c18e1747165a5b4132c5f95', 0, true, true, $dc_command$SELECT 1 AS present FROM dc_square_entries AS e WHERE e.status='pending'
    AND NOT EXISTS(SELECT 1 FROM dc_square_reports r WHERE r.entry_id=e.id)
    AND (e.parent_id IS NULL OR EXISTS(
      SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.parent_id IS NULL
      AND (parent.status='approved' OR (parent.status='pending' AND
        NOT EXISTS(SELECT 1 FROM dc_square_reports r WHERE r.entry_id=parent.id))))) LIMIT 1$dc_command$),
('84455b30d15a3f14453f605fada5324c0a76d05651481af1aff91e014e39a7dc', 1, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.parent_id IS NULL AND e.status='approved' AND (e.parent_id IS NULL OR EXISTS
  (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) AND EXISTS (SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') ORDER BY e.id DESC LIMIT 21$dc_command$),
('86663e1c6404c9d77133ea4b4c00d76f62d8a6bacc649ad7f8db05a6c0d1c9ba', 1, true, true, $dc_command$SELECT id,name FROM social_profiles WHERE auth_id=(($1->>0)::text)$dc_command$),
('867889ea8572dcb6e29d5fbb47e342e128fccd945ead52e0dd487eb9c12944a0', 2, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.parent_id=(($1->>1)::bigint) AND e.status='approved' AND (e.parent_id IS NULL OR EXISTS
  (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) ORDER BY e.id DESC LIMIT 21$dc_command$),
('86c5f7f0daf839a2086ddc31653df2480f509e19b451e6501cc9fab86f4e5a5d', 3, true, true, $dc_command$SELECT t.id,t.kind,t.question,t.answer,t.metadata,t.created_at FROM dc_ai_turns t
  JOIN dc_ai_conversations c ON t.conversation_id=c.id WHERE c.id=(($1->>0)::text) AND c.owner_key=(($1->>1)::text) AND t.id=(($1->>2)::text)$dc_command$),
('8720d3cca60e0ce3dcfd21fb0b2cf550513a8d7a2afdb6404026e2a06955871e', 3, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.parent_id IS NULL AND e.status='approved' AND (e.parent_id IS NULL OR EXISTS
  (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) AND EXISTS (SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AND e.topic=(($1->>1)::text) AND e.id<(($1->>2)::bigint) ORDER BY e.id DESC LIMIT 21$dc_command$),
('8b3da99f594c0da687490b5188fb4c5f522e667658eff94cd08b255edd56e620', 2, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.parent_id IS NULL AND e.status='approved' AND (e.parent_id IS NULL OR EXISTS
  (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) AND e.topic=(($1->>1)::text) ORDER BY e.id DESC LIMIT 21$dc_command$),
('8c2c5e8b4a95d722c47b4980c4b2c0e0108f022bc4bfe88a6a533f5b91f1fc1e', 5, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.parent_id IS NULL AND e.status='approved' AND (e.parent_id IS NULL OR EXISTS
  (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) AND e.topic NOT IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text)) AND e.topic=(($1->>4)::text) ORDER BY e.id DESC LIMIT 21$dc_command$),
('8c4ebc5237a9178dea34b5fc32230aa01058dddb044021cfb4b13f90cdf9a062', 5, false, false, $dc_command$INSERT INTO social_profiles (auth_id,id,name,name_key,created_at)
      VALUES ((($1->>0)::text),(($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::bigint)) ON CONFLICT (auth_id) DO UPDATE SET name=excluded.name,name_key=excluded.name_key$dc_command$),
('8df259c35fdf7ba762f18cd131f9215fad4d0d55092994af6fdb891e2ee32aa9', 1, false, false, $dc_command$DELETE FROM dc_food_search_burst WHERE bucket < (($1->>0)::bigint)$dc_command$),
('90ca954a9febd2d81d7a73ecfef56f93ba114d5421d827e9583a919c7538f18d', 0, true, true, $dc_command$SELECT 1 AS ok$dc_command$),
('91232d51e4cf6d61b70b726bbc9b71416a453bccdccc3cf4179693d024baf2df', 1, true, true, $dc_command$SELECT owner_key FROM dc_ai_conversations WHERE id=(($1->>0)::text)$dc_command$),
('91db52ce11ecdf09eee4b8066828f98de7423ac63ac10eef696b15f644cb1116', 2, true, false, $dc_command$DELETE FROM social_posts WHERE id=(($1->>0)::bigint) AND author_id=(($1->>1)::text) RETURNING id$dc_command$),
('9203e3ebbb75ec967b8a5469ca60f08a6e68ad861d45c97814de0419ef55507c', 15, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text)),((($1->>4)::text)),((($1->>5)::text)),((($1->>6)::text)),((($1->>7)::text)),((($1->>8)::text)),((($1->>9)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>10)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>11)::text),user_id,(($1->>12)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>13)::text))<=(($1->>14)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('930372ef9c64e39fbb230724c68b02c6feb894f12b0c723c1bd5ad61fa30bcc4', 2, true, true, $dc_command$SELECT m.id,m.text,m.author_id AS "authorId",p.name AS "authorName",m.created_at AS "createdAt"
      FROM social_messages m JOIN social_profiles p ON p.id=m.author_id WHERE m.chat_id=(($1->>0)::text) AND m.id<(($1->>1)::bigint)
      ORDER BY m.id DESC LIMIT 51$dc_command$),
('944e03f1107262b0ed3a44c014fe45e6362a6e11a99acb18c2dc0168162a31d2', 5, true, false, $dc_command$INSERT INTO social_posts (author_id,text,created_at)
    SELECT (($1->>0)::text),(($1->>1)::text),(($1->>2)::bigint) WHERE (SELECT COUNT(*) FROM social_posts WHERE author_id=(($1->>3)::text) AND created_at>=(($1->>4)::bigint))<6
    RETURNING id,text,author_id AS "authorId",created_at AS "createdAt"$dc_command$),
('97239de183a9afa8588267e574d0f29409482d7793faf9d0b47ce59019fee37a', 17, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::text),(($1->>7)::text),(($1->>8)::text),(($1->>9)::text),(($1->>10)::text),(($1->>11)::text),(($1->>12)::text),(($1->>13)::text),(($1->>14)::text),(($1->>15)::text),(($1->>16)::text))$dc_command$),
('97dd83c2c67c4a14145ce23399e6a8d2a214b43bf0d9cd3de46dbb969a27b3ba', 16, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::text),(($1->>7)::text),(($1->>8)::text),(($1->>9)::text),(($1->>10)::text),(($1->>11)::text),(($1->>12)::text),(($1->>13)::text),(($1->>14)::text),(($1->>15)::text))$dc_command$),
('98391ef1990bc64c8223aef7058ed27a116c59636d3e18e019b2867b446bbc3d', 24, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text)),((($1->>4)::text)),((($1->>5)::text)),((($1->>6)::text)),((($1->>7)::text)),((($1->>8)::text)),((($1->>9)::text)),((($1->>10)::text)),((($1->>11)::text)),((($1->>12)::text)),((($1->>13)::text)),((($1->>14)::text)),((($1->>15)::text)),((($1->>16)::text)),((($1->>17)::text)),((($1->>18)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>19)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>20)::text),user_id,(($1->>21)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>22)::text))<=(($1->>23)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('99fe5ced28e0e230c11a63e8f7af077cee7264abcebdb0ce91d1ee59f22ff0b9', 1, false, false, $dc_command$DELETE FROM dc_oauth_flows WHERE expires_at<=(($1->>0)::bigint)$dc_command$),
('9b576fbe81e165cd379a581b0e766c8f61a42663605fae3d20df6ee92976cefa', 28, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text)),((($1->>4)::text)),((($1->>5)::text)),((($1->>6)::text)),((($1->>7)::text)),((($1->>8)::text)),((($1->>9)::text)),((($1->>10)::text)),((($1->>11)::text)),((($1->>12)::text)),((($1->>13)::text)),((($1->>14)::text)),((($1->>15)::text)),((($1->>16)::text)),((($1->>17)::text)),((($1->>18)::text)),((($1->>19)::text)),((($1->>20)::text)),((($1->>21)::text)),((($1->>22)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>23)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>24)::text),user_id,(($1->>25)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>26)::text))<=(($1->>27)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('9d74f5a42953970bff98bfd1ec47abc284db86bec93446b98ad43ab33e3a5c0b', 3, true, false, $dc_command$DELETE FROM social_comments WHERE id=(($1->>0)::bigint) AND post_id=(($1->>1)::bigint) AND author_id=(($1->>2)::text) RETURNING id$dc_command$),
('9e351237f3c8714d3987db6786969562b0c80ea00a2b9bd50711795697b51f0f', 4, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.parent_id IS NULL AND e.status='approved' AND (e.parent_id IS NULL OR EXISTS
  (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) AND e.topic NOT IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text)) ORDER BY e.id DESC LIMIT 21$dc_command$),
('a0d09fcee3c200ffa9efc68e2d4f9c3cdc792c0ab309c3a24fc067d6b6fed120', 14, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text)),((($1->>4)::text)),((($1->>5)::text)),((($1->>6)::text)),((($1->>7)::text)),((($1->>8)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>9)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>10)::text),user_id,(($1->>11)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>12)::text))<=(($1->>13)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('a1d164135a952ae95893d19b4bfce805888494548cdc0ded3dfcaeaecd15dd10', 5, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.parent_id IS NULL AND e.status='approved' AND (e.parent_id IS NULL OR EXISTS
  (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) AND EXISTS (SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AND e.topic NOT IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text)) AND e.id<(($1->>4)::bigint) ORDER BY e.id DESC LIMIT 21$dc_command$),
('a29d4ec3f406702da56fd0e77f4aa75fb30dcb77414635b94165dc0cf2b0f6de', 32, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text)),((($1->>4)::text)),((($1->>5)::text)),((($1->>6)::text)),((($1->>7)::text)),((($1->>8)::text)),((($1->>9)::text)),((($1->>10)::text)),((($1->>11)::text)),((($1->>12)::text)),((($1->>13)::text)),((($1->>14)::text)),((($1->>15)::text)),((($1->>16)::text)),((($1->>17)::text)),((($1->>18)::text)),((($1->>19)::text)),((($1->>20)::text)),((($1->>21)::text)),((($1->>22)::text)),((($1->>23)::text)),((($1->>24)::text)),((($1->>25)::text)),((($1->>26)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>27)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>28)::text),user_id,(($1->>29)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>30)::text))<=(($1->>31)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('a42243188932f74701bfeef1688f54b8e06cadca1cb9d9ac62f371dac1c6aaf9', 1, false, false, $dc_command$DELETE FROM dc_android_oauth_tickets WHERE expires_at<=(($1->>0)::bigint)$dc_command$),
('a47ea69ac914fc7fde11a30775902db74f7b023d55a01ab0bc7d1e65d19c7fc0', 5, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.parent_id IS NULL AND e.status='approved' AND (e.parent_id IS NULL OR EXISTS
  (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) AND e.topic NOT IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text)) AND e.id<(($1->>4)::bigint) ORDER BY e.id DESC LIMIT 21$dc_command$),
('a67c53c12b921373871309aed37fa32cb060c5873f35545c53b0072e6c6f47d3', 2, true, true, $dc_command$SELECT c.id,c.kind,c.owner_id AS "ownerId" FROM social_chat_members m
    JOIN social_chats c ON c.id=m.chat_id WHERE m.user_id=(($1->>0)::text) AND m.chat_id=(($1->>1)::text)$dc_command$),
('a73d4cf8f4b329b35baf082da4d6363c19c6bda566820b2aaefcaa198e72653a', 3, true, true, $dc_command$SELECT COUNT(*) AS "likeCount",
    EXISTS(SELECT 1 FROM social_likes WHERE post_id=(($1->>0)::bigint) AND user_id=(($1->>1)::text)) AS liked FROM social_likes WHERE post_id=(($1->>2)::bigint)$dc_command$),
('a95678a074d1bdde6902660fd670e7924e2475cb63b79aebe16d9b4f17528554', 4, true, true, $dc_command$SELECT m.reference,m.display_name,m.account_id,m.revision,a.username
    FROM dc_team_members m LEFT JOIN dc_password_accounts a ON a.account_id=m.account_id
    WHERE m.status=(($1->>0)::text) AND m.account_id<>(($1->>1)::text) ORDER BY m.requested_at DESC,m.reference LIMIT (($1->>2)::bigint) OFFSET (($1->>3)::bigint)$dc_command$),
('aafc26d808cc2d8fce3a6ce46073ee4c5946f56780df663ada7e62ad37eeb06b', 3, true, true, $dc_command$SELECT conversation_id,id,created_at,kind,substr(question,1,140) AS preview
    FROM dc_ai_turns WHERE created_at>=(($1->>0)::bigint) AND created_at<(($1->>1)::bigint) ORDER BY created_at DESC,conversation_id DESC,id DESC
    LIMIT 20 OFFSET (($1->>2)::bigint)$dc_command$),
('abe2b3069d1340bc401ac2311f49ac267e4b70acce6f120037ca78d951289558', 1, true, true, $dc_command$SELECT * FROM dc_search_feedback WHERE search_id=(($1->>0)::text) ORDER BY updated_at DESC$dc_command$),
('acc84e5c6be9621195ee4de65a0f5f6716cbba30a8f05553a7b2e7928a64ca2e', 4, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.parent_id=(($1->>1)::bigint) AND e.status='approved' AND (e.parent_id IS NULL OR EXISTS
  (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) AND e.topic=(($1->>2)::text) AND e.id<(($1->>3)::bigint) ORDER BY e.id DESC LIMIT 21$dc_command$),
('ad270f3b8ef3094ce62e9dddf37929b9c08ff99d26fd94a8b2d70c34f8d89df3', 5, true, false, $dc_command$INSERT INTO dc_password_attempts (id,expires_at,attempts)
    VALUES ((($1->>0)::text),(($1->>1)::bigint),1)
    ON CONFLICT(id) DO UPDATE SET
      expires_at=excluded.expires_at,
      attempts=CASE WHEN dc_password_attempts.expires_at<=(($1->>2)::bigint) THEN 1 ELSE dc_password_attempts.attempts+1 END
    WHERE dc_password_attempts.expires_at<=(($1->>3)::bigint) OR dc_password_attempts.attempts<(($1->>4)::integer)
    RETURNING attempts$dc_command$),
('b000d4b4dada88fe9660894f22d3cc707b28d581c2c6b70d60f1c0d183f80f68', 3, true, true, $dc_command$SELECT p.id,p.text,p.author_id AS "authorId",a.name AS "authorName",p.created_at AS "createdAt",
  (SELECT COUNT(*) FROM social_likes l WHERE l.post_id=p.id) AS "likeCount",
  EXISTS(SELECT 1 FROM social_likes l WHERE l.post_id=p.id AND l.user_id=(($1->>0)::text)) AS liked,
  (SELECT COUNT(*) FROM social_comments c WHERE c.post_id=p.id) AS "commentCount"
  FROM social_posts p JOIN social_profiles a ON a.id=p.author_id WHERE ((CASE WHEN substr(a.auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>1)::integer) AND substr(a.auth_id,1,6)<>'guest:') AND p.id=(($1->>2)::bigint)$dc_command$),
('b03a3b86198dd043f4d1a90ad2b5946b0aa4e532488ee491bd06200a18faa100', 20, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text)),((($1->>4)::text)),((($1->>5)::text)),((($1->>6)::text)),((($1->>7)::text)),((($1->>8)::text)),((($1->>9)::text)),((($1->>10)::text)),((($1->>11)::text)),((($1->>12)::text)),((($1->>13)::text)),((($1->>14)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>15)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>16)::text),user_id,(($1->>17)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>18)::text))<=(($1->>19)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('b0bc7016c40b617163e405c123754aa15173f86d84cd75af057f3df1fee51a85', 2, false, false, $dc_command$INSERT INTO dc_food_search_burst (bucket, client, used) VALUES ((($1->>0)::bigint), (($1->>1)::text), 1)
    ON CONFLICT(bucket, client) DO UPDATE SET used=dc_food_search_burst.used+1 WHERE dc_food_search_burst.used < 8$dc_command$),
('b35cec5eafeb7e7138bb20b39715797dc7ac68a262d99bce85e0b52fb4e18b89', 19, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::text),(($1->>7)::text),(($1->>8)::text),(($1->>9)::text),(($1->>10)::text),(($1->>11)::text),(($1->>12)::text),(($1->>13)::text),(($1->>14)::text),(($1->>15)::text),(($1->>16)::text),(($1->>17)::text),(($1->>18)::text))$dc_command$),
('b8861d909d544f9ced78c8bb2fe9c765e8a922e5d6c3c30271e5d432c341cd01', 3, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.parent_id IS NULL AND e.status='approved' AND (e.parent_id IS NULL OR EXISTS
  (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) AND e.topic=(($1->>1)::text) AND e.id<(($1->>2)::bigint) ORDER BY e.id DESC LIMIT 21$dc_command$),
('b995ff357465e48a9f29edc2771da490830262ed2e0b8f3eb6a19dc181f96ccc', 31, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text)),((($1->>4)::text)),((($1->>5)::text)),((($1->>6)::text)),((($1->>7)::text)),((($1->>8)::text)),((($1->>9)::text)),((($1->>10)::text)),((($1->>11)::text)),((($1->>12)::text)),((($1->>13)::text)),((($1->>14)::text)),((($1->>15)::text)),((($1->>16)::text)),((($1->>17)::text)),((($1->>18)::text)),((($1->>19)::text)),((($1->>20)::text)),((($1->>21)::text)),((($1->>22)::text)),((($1->>23)::text)),((($1->>24)::text)),((($1->>25)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>26)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>27)::text),user_id,(($1->>28)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>29)::text))<=(($1->>30)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('b9ce0546135d00d964683e565da010b9c483e53fca3609e87e93f538dcabc962', 2, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text))$dc_command$),
('bacaa34eaced8225ee70203f8da5f7c7cefb56abffdadd63fe296d9a6f6702b2', 20, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::text),(($1->>7)::text),(($1->>8)::text),(($1->>9)::text),(($1->>10)::text),(($1->>11)::text),(($1->>12)::text),(($1->>13)::text),(($1->>14)::text),(($1->>15)::text),(($1->>16)::text),(($1->>17)::text),(($1->>18)::text),(($1->>19)::text))$dc_command$),
('beb03b37b66de5ac20f2f5071cc79cf79abb493a9c39e23f8dd8c38a5f541f22', 4, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.author_id=(($1->>0)::text) AND (e.parent_id IS NULL OR EXISTS (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) AND e.topic NOT IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text)) ORDER BY e.id DESC LIMIT 21$dc_command$),
('bf051e0c081c976b53e197362ec76e3502d21056410187c9f8ce08828f8fc8fc', 7, false, false, $dc_command$UPDATE dc_ai_conversations SET updated_at=(($1->>0)::bigint) WHERE id=(($1->>1)::text) AND owner_key=(($1->>2)::text) AND updated_at<(($1->>3)::bigint)
      AND EXISTS(SELECT 1 FROM dc_ai_turns WHERE conversation_id=(($1->>4)::text) AND id=(($1->>5)::text) AND created_at=(($1->>6)::bigint))$dc_command$),
('c1b956e2425814d2c7e7918f2aabc72f8000a655fc78d43c7ab5497b09cac28b', 3, false, false, $dc_command$DELETE FROM dc_square_marks WHERE entry_id=(($1->>0)::bigint) AND user_id=(($1->>1)::text) AND kind=(($1->>2)::text)$dc_command$),
('c6e0b477a28162d34fa4d4f89c7db9bd1aef77deb07ebee2a7a69d44d13a8346', 3, false, false, $dc_command$INSERT INTO social_chat_members (chat_id,user_id,joined_at)
      SELECT id,(($1->>0)::text),(($1->>1)::bigint) FROM social_chats WHERE id=(($1->>2)::text) ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('c722648065cfac97051940e95638d20e47f6b18ba5cc8c4192820031c6a85462', 5, true, false, $dc_command$UPDATE dc_team_members SET status=(($1->>0)::text),revision=revision+1
    WHERE reference=(($1->>1)::text) AND account_id<>(($1->>2)::text) AND revision=(($1->>3)::integer) AND status<>(($1->>4)::text) RETURNING status$dc_command$),
('c8cde85066b7016f488cad6b8155e5736512907fdf4189894cc084e27520a400', 2, false, false, $dc_command$UPDATE dc_campus_saved SET saved=FALSE WHERE user_id=(($1->>0)::text) AND dish_id=(($1->>1)::text)$dc_command$),
('c91ee7f6ab96521f2e703c1e02fe7e847055ac049aee0cdb55490c4876819380', 27, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::text),(($1->>7)::text),(($1->>8)::text),(($1->>9)::text),(($1->>10)::text),(($1->>11)::text),(($1->>12)::text),(($1->>13)::text),(($1->>14)::text),(($1->>15)::text),(($1->>16)::text),(($1->>17)::text),(($1->>18)::text),(($1->>19)::text),(($1->>20)::text),(($1->>21)::text),(($1->>22)::text),(($1->>23)::text),(($1->>24)::text),(($1->>25)::text),(($1->>26)::text))$dc_command$),
('ca4e20ee9c21451be95a188313207ae787712364a80c405612b6e5ca3ad33872', 2, false, false, $dc_command$UPDATE dc_square_entries SET status=(($1->>0)::text) WHERE id=(($1->>1)::bigint) AND status IN ('pending','approved')$dc_command$),
('cd52a23399099d89823910cf97e5fdb3b86ed856c959dc5d146cf2e8a93df3f5', 4, false, false, $dc_command$INSERT INTO dc_campus_saved(user_id,dish_id,saved,updated_at) VALUES((($1->>0)::text),(($1->>1)::text),(($1->>2)::boolean),(($1->>3)::bigint))
    ON CONFLICT(user_id,dish_id) DO UPDATE SET saved=excluded.saved,updated_at=excluded.updated_at
    WHERE dc_campus_saved.saved != excluded.saved$dc_command$),
('d01c1178645139836df9ca96c6ad20cf14d6c3b06790aa4b5aaca0eee297cae9', 18, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::text),(($1->>7)::text),(($1->>8)::text),(($1->>9)::text),(($1->>10)::text),(($1->>11)::text),(($1->>12)::text),(($1->>13)::text),(($1->>14)::text),(($1->>15)::text),(($1->>16)::text),(($1->>17)::text))$dc_command$),
('d08275ae0ded00b634a52b491473dc1b650ad3b4e31d527f928d932851252e20', 2, true, true, $dc_command$SELECT account_id FROM dc_sessions WHERE token_hash=(($1->>0)::text) AND expires_at>(($1->>1)::bigint)$dc_command$),
('d1196770dcf86d7d61fc895437918da1225d2da46d5d7ce88b4d7b674aaf6887', 1, true, true, $dc_command$SELECT status FROM dc_team_members WHERE account_id=(($1->>0)::text)$dc_command$),
('d231682ff944d5b5d2a64300fe2a2f2a70be212404c7ea44a90d60c34fb0aa0e', 2, true, true, $dc_command$SELECT c.id,c.text,c.author_id AS "authorId",p.name AS "authorName",c.created_at AS "createdAt"
      FROM social_comments c JOIN social_profiles p ON p.id=c.author_id
      WHERE c.post_id=(($1->>0)::bigint) AND c.id>(($1->>1)::bigint) ORDER BY c.id LIMIT 51$dc_command$),
('d2994450ebdca9f3d8189cb41a61d39596caf699444e892b20331cc8468ba4cc', 8, true, true, $dc_command$WITH sent AS (INSERT INTO social_messages (chat_id,author_id,text,created_at)
      SELECT (($1->>0)::text),(($1->>1)::text),(($1->>2)::text),(($1->>3)::bigint) WHERE (SELECT COUNT(*) FROM social_messages WHERE author_id=(($1->>4)::text) AND created_at>=(($1->>5)::bigint))<36
      RETURNING id,text,author_id AS "authorId",created_at AS "createdAt"), updated AS (
      UPDATE social_chats SET updated_at=GREATEST(updated_at,(($1->>6)::bigint)) WHERE id=(($1->>7)::text) AND EXISTS(SELECT 1 FROM sent)
    ) SELECT * FROM sent$dc_command$),
('d68b05ca047508e86f263d15fafb3f4d3c7d581c67bc6a73f50f73cf73242dab', 24, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::text),(($1->>7)::text),(($1->>8)::text),(($1->>9)::text),(($1->>10)::text),(($1->>11)::text),(($1->>12)::text),(($1->>13)::text),(($1->>14)::text),(($1->>15)::text),(($1->>16)::text),(($1->>17)::text),(($1->>18)::text),(($1->>19)::text),(($1->>20)::text),(($1->>21)::text),(($1->>22)::text),(($1->>23)::text))$dc_command$),
('d6e055dd3dcb131a637ef2380b29b3b9121db026006fe01b468857adfc58622e', 7, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::text))$dc_command$),
('d76862961ccb8fd972014a8636450b91b3e656238e79737bfcf82473589ca82f', 34, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text)),((($1->>4)::text)),((($1->>5)::text)),((($1->>6)::text)),((($1->>7)::text)),((($1->>8)::text)),((($1->>9)::text)),((($1->>10)::text)),((($1->>11)::text)),((($1->>12)::text)),((($1->>13)::text)),((($1->>14)::text)),((($1->>15)::text)),((($1->>16)::text)),((($1->>17)::text)),((($1->>18)::text)),((($1->>19)::text)),((($1->>20)::text)),((($1->>21)::text)),((($1->>22)::text)),((($1->>23)::text)),((($1->>24)::text)),((($1->>25)::text)),((($1->>26)::text)),((($1->>27)::text)),((($1->>28)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>29)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>30)::text),user_id,(($1->>31)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>32)::text))<=(($1->>33)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('d7b5b141b1d1c22d89d8670119511e8b525308fc11aa7c3d68ee18ae7dfee7d2', 25, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::text),(($1->>7)::text),(($1->>8)::text),(($1->>9)::text),(($1->>10)::text),(($1->>11)::text),(($1->>12)::text),(($1->>13)::text),(($1->>14)::text),(($1->>15)::text),(($1->>16)::text),(($1->>17)::text),(($1->>18)::text),(($1->>19)::text),(($1->>20)::text),(($1->>21)::text),(($1->>22)::text),(($1->>23)::text),(($1->>24)::text))$dc_command$),
('dcd1618e7dd5d3b24f53fcee13302373bbd0761e75e474987ef42d4123884b95', 0, true, true, $dc_command$SELECT COUNT(*) AS total,COALESCE(SUM(CASE WHEN outcome='empty' THEN 1 ELSE 0 END),0) AS empty_count,
      COALESCE(SUM(CASE WHEN outcome='error' THEN 1 ELSE 0 END),0) AS errors,COALESCE(SUM(CASE WHEN mode='fallback' THEN 1 ELSE 0 END),0) AS fallback,
      COALESCE(SUM(CASE WHEN EXISTS(SELECT 1 FROM dc_search_feedback f WHERE f.search_id=s.id) THEN 1 ELSE 0 END),0) AS answered
      FROM dc_search_records s$dc_command$),
('df67d60e56c2a82a52000cc642681ee2455453af684967326797586fce6f0036', 8, false, false, $dc_command$INSERT INTO social_chats (id,kind,name,owner_id,created_at,updated_at)
    SELECT (($1->>0)::text),(($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::bigint),(($1->>5)::bigint) WHERE (SELECT COUNT(*) FROM social_chats WHERE owner_id=(($1->>6)::text) AND created_at>=(($1->>7)::bigint))<20
    ON CONFLICT(id) DO NOTHING$dc_command$),
('dfd07d8f188a63b8bda8dfe04e934a0137fde4128b998b80595f9a0d16bb2530', 1, false, false, $dc_command$DELETE FROM dc_sessions WHERE expires_at<=(($1->>0)::bigint)$dc_command$),
('e0cbd56c2cf20f41e1c67bab04b3897aae6625ceccd6633e1922303f6872ba22', 1, false, false, $dc_command$DELETE FROM dc_sessions WHERE token_hash=(($1->>0)::text)$dc_command$),
('e138e844ee20899019bb4b0b7f218916bb0b8c444e7b0fb2193dd04402883f96', 2, true, true, $dc_command$SELECT CAST((created_at + 28800000) / 86400000 AS BIGINT) AS daynum,
    COUNT(*) AS total, SUM(CASE WHEN kind='food' THEN 1 ELSE 0 END) AS food
    FROM dc_ai_turns WHERE created_at>=(($1->>0)::bigint) AND created_at<(($1->>1)::bigint) GROUP BY 1 ORDER BY 1 DESC$dc_command$),
('e14152a33af564db59b11ddbc266aef82bdfade065b063a695c6ac542f3e1c49', 8, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>3)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>4)::text),user_id,(($1->>5)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>6)::text))<=(($1->>7)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('e27e99bad25588b283d308bf3ba4ef4006dae758625df82d04b99c42aabb0c57', 11, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text)),((($1->>4)::text)),((($1->>5)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>6)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>7)::text),user_id,(($1->>8)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>9)::text))<=(($1->>10)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('e30c709a9120b44e934ee28262ba016e311c0804e2b3fcec83a7c74eefd67c10', 0, true, true, $dc_command$SELECT id,dish_name,place,kind,message,created_at FROM dc_campus_feedback
      WHERE status='pending' ORDER BY id ASC LIMIT 35$dc_command$),
('e472f0c03512a806bab84ce62ee2d83c5352d7217485f6ac54de9e4c76adfebd', 6, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>1)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>2)::text),user_id,(($1->>3)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>4)::text))<=(($1->>5)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('e490c1547ad59b611301f7089b38b934de7519f194d373a0edac01ba8dcf50f2', 1, true, true, $dc_command$SELECT account_id,salt,password_hash FROM dc_password_accounts WHERE username=(($1->>0)::text)$dc_command$),
('e50572b25ce24f560c751dbc5fe2e55198006a09159d9db516265637996650b4', 7, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>2)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>3)::text),user_id,(($1->>4)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>5)::text))<=(($1->>6)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('e795af90ae1f3477211e0e1fde1d7852433fcfbb20a9a7975a6650e79b5a6ee1', 1, true, true, $dc_command$SELECT p.id,p.name FROM social_chat_members m JOIN social_profiles p ON p.id=m.user_id
    WHERE m.chat_id=(($1->>0)::text) ORDER BY m.joined_at,p.name_key$dc_command$),
('e7cd5fdbbedd203c9b161e93f46f4d4200224519b474a9c9b4ae787904e238d7', 4, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text))$dc_command$),
('e8e5747be43075779757b6da141203a843f4851a581e498ee010cadad48dc006', 2, true, true, $dc_command$SELECT e.id,e.parent_id AS "parentId",e.topic,e.body AS text,e.created_at AS "createdAt",e.status,p.name AS "authorName",
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AS saved,
  EXISTS(SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='like') AS liked,
  (SELECT COUNT(*) FROM dc_square_marks m WHERE m.entry_id=e.id AND m.kind='like') AS likes,
  (SELECT COUNT(*) FROM dc_square_entries c WHERE c.parent_id=e.id AND c.status='approved') AS comments
  FROM dc_square_entries e JOIN social_profiles p ON p.id=e.author_id WHERE e.parent_id IS NULL AND e.status='approved' AND (e.parent_id IS NULL OR EXISTS
  (SELECT 1 FROM dc_square_entries parent WHERE parent.id=e.parent_id AND parent.status='approved')) AND EXISTS (SELECT 1 FROM dc_square_marks m WHERE m.entry_id=e.id AND m.user_id=(($1->>0)::text) AND m.kind='save') AND e.topic=(($1->>1)::text) ORDER BY e.id DESC LIMIT 21$dc_command$),
('ea3e808507f750ec58c19c40035b3c7d87356b285ecddc88945d759560fa9e32', 5, true, false, $dc_command$INSERT INTO dc_password_attempts(id,expires_at,attempts) VALUES((($1->>0)::text),(($1->>1)::bigint),1)
    ON CONFLICT(id) DO UPDATE SET expires_at=excluded.expires_at,
      attempts=CASE WHEN dc_password_attempts.expires_at<=(($1->>2)::bigint) THEN 1 ELSE dc_password_attempts.attempts+1 END
    WHERE dc_password_attempts.expires_at<=(($1->>3)::bigint) OR dc_password_attempts.attempts<(($1->>4)::integer) RETURNING attempts$dc_command$),
('eab1293938da6b85e6381eddd24e9da42c8c235481f7f10b3369c7e6a14f883e', 21, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::text),(($1->>7)::text),(($1->>8)::text),(($1->>9)::text),(($1->>10)::text),(($1->>11)::text),(($1->>12)::text),(($1->>13)::text),(($1->>14)::text),(($1->>15)::text),(($1->>16)::text),(($1->>17)::text),(($1->>18)::text),(($1->>19)::text),(($1->>20)::text))$dc_command$),
('eb2d7904dad68a43e6f3bc55e89ecefd6a112bc3ed45b695c9135b97aeafae71', 3, true, false, $dc_command$UPDATE dc_campus_feedback SET status=(($1->>0)::text),closed_at=(($1->>1)::bigint)
    WHERE id=(($1->>2)::bigint) AND status='pending' RETURNING id$dc_command$),
('f05cd19d5745df8e19b4893261ee507beec6c8b293913dcb0f12f742ce75b3a3', 3, false, false, $dc_command$INSERT INTO dc_square_marks(entry_id,user_id,kind) VALUES((($1->>0)::bigint),(($1->>1)::text),(($1->>2)::text)) ON CONFLICT DO NOTHING$dc_command$),
('f06869feac5df6a0f189cd30debf51c69fbb43a8593ff5fe3aa18d1b873e5f70', 4, false, false, $dc_command$INSERT INTO dc_team_members(account_id,reference,display_name,status,requested_at)
    VALUES((($1->>0)::text),(($1->>1)::text),(($1->>2)::text),'pending',(($1->>3)::bigint)) ON CONFLICT(account_id) DO NOTHING$dc_command$),
('f1ac552e1385e631b1f7e4d0a89286b72d51427f5f65a8599d5ad01ef86f3162', 2, true, true, $dc_command$SELECT 1 FROM dc_search_records WHERE id=(($1->>0)::text) AND session_hash=(($1->>1)::text)$dc_command$),
('f3e0bf8a56edcf626c0840e20ff51910d479ab09c99aa2517acd133c426095d5', 1, true, true, $dc_command$SELECT m.id,m.text,m.author_id AS "authorId",p.name AS "authorName",m.created_at AS "createdAt"
      FROM social_messages m JOIN social_profiles p ON p.id=m.author_id WHERE m.chat_id=(($1->>0)::text)
      ORDER BY m.id DESC LIMIT 51$dc_command$),
('f4f8dc54a3dff371a21cfbe06c39eb7e2efd218af7b69ee3e86c36ebfcc82adf', 6, false, false, $dc_command$INSERT INTO dc_android_oauth_tickets
      (ticket_hash, origin, challenge, account_id, next, expires_at) VALUES ((($1->>0)::text),(($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::bigint))$dc_command$),
('f80f4bb0dea63eae396f6c3164c63414b6a9f359829bf7062014435e59727397', 4, true, true, $dc_command$SELECT
    (SELECT tags FROM dc_campus_preferences WHERE user_id=(($1->>0)::text)) AS tags,
    (SELECT personalized FROM dc_campus_preferences WHERE user_id=(($1->>1)::text)) AS personalized,
    EXISTS(SELECT 1 FROM dc_campus_saved WHERE user_id=(($1->>2)::text)) AS has_saved,
    (SELECT COALESCE(json_agg(dish_id),'[]'::json)::text FROM (
      SELECT dish_id FROM dc_campus_saved WHERE user_id=(($1->>3)::text) AND saved=TRUE ORDER BY updated_at DESC,dish_id
    ) saved_items) AS saved$dc_command$),
('f8411aeb9fbf270cf9bd317d22f68e66b74a7f3d03fb4b7d6a3d5ad3741086e9', 13, false, false, $dc_command$WITH incoming(user_id) AS (VALUES ((($1->>0)::text)),((($1->>1)::text)),((($1->>2)::text)),((($1->>3)::text)),((($1->>4)::text)),((($1->>5)::text)),((($1->>6)::text)),((($1->>7)::text))), missing(user_id) AS (
      SELECT user_id FROM incoming WHERE NOT EXISTS (
        SELECT 1 FROM social_chat_members old WHERE old.chat_id=(($1->>8)::text) AND old.user_id=incoming.user_id))
    INSERT INTO social_chat_members (chat_id,user_id,joined_at)
    SELECT (($1->>9)::text),user_id,(($1->>10)::bigint) FROM missing WHERE (SELECT COUNT(*) FROM missing) +
      (SELECT COUNT(*) FROM social_chat_members WHERE chat_id=(($1->>11)::text))<=(($1->>12)::bigint)
    ON CONFLICT(chat_id,user_id) DO NOTHING$dc_command$),
('f8b1189838a412e0a2e81da03ff5ea5761eafc813d7ceb37f89426dd3f5c45f5', 9, false, false, $dc_command$INSERT INTO dc_search_records(id,session_hash,parent_id,created_at,mode,outcome,snapshot)
    SELECT (($1->>0)::text),(($1->>1)::text),(($1->>2)::text),(($1->>3)::bigint),(($1->>4)::text),(($1->>5)::text),(($1->>6)::text) WHERE (SELECT COUNT(*) FROM dc_search_records WHERE session_hash=(($1->>7)::text) AND created_at>=(($1->>8)::bigint))<240
    ON CONFLICT(id) DO NOTHING$dc_command$),
('fe0202fea5cb8d414e5ecb10cf7cd8bda39643dc8632863dfa32a6d0c49ccd89', 5, false, false, $dc_command$INSERT INTO social_profiles(auth_id,id,name,name_key,created_at) VALUES((($1->>0)::text),(($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::bigint))$dc_command$),
('fe8b5de6a9fdd43fb815e9c24ab31b9e7d2424d2098691fe1db6744f81f116b0', 11, true, true, $dc_command$SELECT COUNT(*) AS total FROM social_profiles WHERE ((CASE WHEN substr(auth_id,1,6)='oauth:' THEN 1 ELSE 0 END)=(($1->>0)::integer) AND substr(auth_id,1,6)<>'guest:')
    AND id IN ((($1->>1)::text),(($1->>2)::text),(($1->>3)::text),(($1->>4)::text),(($1->>5)::text),(($1->>6)::text),(($1->>7)::text),(($1->>8)::text),(($1->>9)::text),(($1->>10)::text))$dc_command$)
ON CONFLICT(id) DO UPDATE SET arg_count=excluded.arg_count,returns_rows=excluded.returns_rows,is_read=excluded.is_read,command=excluded.command;
NOTIFY pgrst, 'reload schema';
COMMIT;
