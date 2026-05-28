SELECT 'notifications' AS table_name, COUNT(*) AS rows FROM notifications;
SELECT 'conversations' AS table_name, COUNT(*) AS rows FROM conversations;
SELECT 'messages' AS table_name, COUNT(*) AS rows FROM messages;
SELECT 'favorites' AS table_name, COUNT(*) AS rows FROM favorites;
SELECT 'reviews' AS table_name, COUNT(*) AS rows FROM reviews;

SELECT conname FROM pg_constraint WHERE conrelid = 'favorites'::regclass ORDER BY conname;
SELECT indexname FROM pg_indexes WHERE tablename IN ('notifications','messages','favorites','reviews') ORDER BY tablename, indexname;
