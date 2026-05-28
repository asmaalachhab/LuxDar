-- Validation Assistant IA LuxDar
SELECT 'ai_recommendations' AS table_name, COUNT(*) AS rows FROM ai_recommendations;
SELECT 'crm_leads' AS table_name, COUNT(*) AS rows FROM crm_leads;
SELECT 'client_attributions' AS table_name, COUNT(*) AS rows FROM client_attributions;

SELECT l.id, l.source, l.city, l.budget_max, l.status, l.created_at,
       client.email AS client_email, agent_user.email AS agent_email
FROM crm_leads l
LEFT JOIN users client ON client.id=l.client_id
LEFT JOIN agents a ON a.id=l.assigned_agent_id
LEFT JOIN users agent_user ON agent_user.id=a.user_id
ORDER BY l.created_at DESC
LIMIT 20;
