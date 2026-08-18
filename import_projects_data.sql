-- ProjectZone Data Import Script
-- Import your existing projects: Agile Portfolio, Rijksuniversiteit Groningen, Demi Ormel
-- Run this in your Supabase SQL Editor

-- First, get your user ID (replace with your actual user ID from Supabase Auth)
-- You can find this in Supabase Dashboard → Authentication → Users
-- For now, we'll use a placeholder that you'll need to replace

-- Replace 'YOUR_USER_ID_HERE' with your actual user ID from Supabase
-- To find your user ID: Go to Supabase Dashboard → Authentication → Users → Copy the UUID

-- Insert Projects
INSERT INTO projects (id, name, created_date, ai_summary, icon_image_path, sort_order, is_archived, user_id, created_at, updated_at) VALUES
-- Agile Portfolio Project
('550e8400-e29b-41d4-a716-446655440001', 'Agile Portfolio', '2024-10-15 09:00:00+00', 
 'Een uitgebreid portfolio project dat verschillende agile methodologieën en frameworks demonstreert. Het project toont ervaring met Scrum, Kanban en Lean development practices.',
 NULL, 0, false, 'YOUR_USER_ID_HERE', NOW(), NOW()),

-- Rijksuniversiteit Groningen Project  
('550e8400-e29b-41d4-a716-446655440002', 'Rijksuniversiteit Groningen', '2024-10-10 14:30:00+00',
 'Academisch project gerelateerd aan de Rijksuniversiteit Groningen. Focus op onderzoek, samenwerking en kennisontwikkeling binnen de universitaire context.',
 NULL, 1, false, 'YOUR_USER_ID_HERE', NOW(), NOW()),

-- Demi Ormel Project
('550e8400-e29b-41d4-a716-446655440003', 'Demi Ormel', '2024-10-20 11:15:00+00',
 'Project gerelateerd aan Demi Ormel, waarschijnlijk een persoonlijk of professioneel project. Details en context zijn specifiek voor deze samenwerking.',
 NULL, 2, false, 'YOUR_USER_ID_HERE', NOW(), NOW());

-- Insert Todo Items for Agile Portfolio
INSERT INTO todo_items (id, title, is_completed, created_date, project_id, user_id, created_at, updated_at) VALUES
('660e8400-e29b-41d4-a716-446655440001', 'Scrum framework implementatie', false, '2024-10-15 09:30:00+00', '550e8400-e29b-41d4-a716-446655440001', 'YOUR_USER_ID_HERE', NOW(), NOW()),
('660e8400-e29b-41d4-a716-446655440002', 'Kanban board setup', true, '2024-10-15 10:00:00+00', '550e8400-e29b-41d4-a716-446655440001', 'YOUR_USER_ID_HERE', NOW(), NOW()),
('660e8400-e29b-41d4-a716-446655440003', 'Sprint planning sessie', false, '2024-10-15 11:00:00+00', '550e8400-e29b-41d4-a716-446655440001', 'YOUR_USER_ID_HERE', NOW(), NOW()),
('660e8400-e29b-41d4-a716-446655440004', 'Retrospective meeting', false, '2024-10-15 12:00:00+00', '550e8400-e29b-41d4-a716-446655440001', 'YOUR_USER_ID_HERE', NOW(), NOW());

-- Insert Todo Items for Rijksuniversiteit Groningen
INSERT INTO todo_items (id, title, is_completed, created_date, project_id, user_id, created_at, updated_at) VALUES
('660e8400-e29b-41d4-a716-446655440005', 'Literatuuronderzoek', true, '2024-10-10 15:00:00+00', '550e8400-e29b-41d4-a716-446655440002', 'YOUR_USER_ID_HERE', NOW(), NOW()),
('660e8400-e29b-41d4-a716-446655440006', 'Data analyse', false, '2024-10-10 16:00:00+00', '550e8400-e29b-41d4-a716-446655440002', 'YOUR_USER_ID_HERE', NOW(), NOW()),
('660e8400-e29b-41d4-a716-446655440007', 'Rapportage schrijven', false, '2024-10-10 17:00:00+00', '550e8400-e29b-41d4-a716-446655440002', 'YOUR_USER_ID_HERE', NOW(), NOW()),
('660e8400-e29b-41d4-a716-446655440008', 'Presentatie voorbereiden', false, '2024-10-10 18:00:00+00', '550e8400-e29b-41d4-a716-446655440002', 'YOUR_USER_ID_HERE', NOW(), NOW());

-- Insert Todo Items for Demi Ormel
INSERT INTO todo_items (id, title, is_completed, created_date, project_id, user_id, created_at, updated_at) VALUES
('660e8400-e29b-41d4-a716-446655440009', 'Project kickoff meeting', true, '2024-10-20 12:00:00+00', '550e8400-e29b-41d4-a716-446655440003', 'YOUR_USER_ID_HERE', NOW(), NOW()),
('660e8400-e29b-41d4-a716-446655440010', 'Requirements analyse', false, '2024-10-20 13:00:00+00', '550e8400-e29b-41d4-a716-446655440003', 'YOUR_USER_ID_HERE', NOW(), NOW()),
('660e8400-e29b-41d4-a716-446655440011', 'Prototype ontwikkeling', false, '2024-10-20 14:00:00+00', '550e8400-e29b-41d4-a716-446655440003', 'YOUR_USER_ID_HERE', NOW(), NOW()),
('660e8400-e29b-41d4-a716-446655440012', 'Testing en validatie', false, '2024-10-20 15:00:00+00', '550e8400-e29b-41d4-a716-446655440003', 'YOUR_USER_ID_HERE', NOW(), NOW());

-- Insert Contact Moments for Agile Portfolio
INSERT INTO contact_moments (id, date, title, notes, participants, contact_type, project_id, user_id, created_at, updated_at) VALUES
('770e8400-e29b-41d4-a716-446655440001', '2024-10-16 10:00:00+00', 'Sprint Planning Meeting', 
 'Besproken: user stories, story points, sprint goals. Team is gemotiveerd en klaar voor de nieuwe sprint.',
 'Scrum Master, Product Owner, Development Team', 'Meeting', '550e8400-e29b-41d4-a716-446655440001', 'YOUR_USER_ID_HERE', NOW(), NOW()),
('770e8400-e29b-41d4-a716-446655440002', '2024-10-18 15:30:00+00', 'Daily Standup', 
 'Status update van alle teamleden. Geen blockers gemeld. Goed voortgang op alle taken.',
 'Development Team', 'Meeting', '550e8400-e29b-41d4-a716-446655440001', 'YOUR_USER_ID_HERE', NOW(), NOW());

-- Insert Contact Moments for Rijksuniversiteit Groningen
INSERT INTO contact_moments (id, date, title, notes, participants, contact_type, project_id, user_id, created_at, updated_at) VALUES
('770e8400-e29b-41d4-a716-446655440003', '2024-10-12 14:00:00+00', 'Supervisor Meeting', 
 'Besproken: onderzoeksmethodologie, tijdlijn, verwachtingen. Positieve feedback op eerste concepten.',
 'Prof. Dr. Supervisor, Onderzoeker', 'Meeting', '550e8400-e29b-41d4-a716-446655440002', 'YOUR_USER_ID_HERE', NOW(), NOW()),
('770e8400-e29b-41d4-a716-446655440004', '2024-10-14 16:00:00+00', 'Peer Review Session', 
 'Feedback ontvangen van collega-onderzoekers. Constructieve suggesties voor verbetering.',
 'Research Team', 'Meeting', '550e8400-e29b-41d4-a716-446655440002', 'YOUR_USER_ID_HERE', NOW(), NOW());

-- Insert Contact Moments for Demi Ormel
INSERT INTO contact_moments (id, date, title, notes, participants, contact_type, project_id, user_id, created_at, updated_at) VALUES
('770e8400-e29b-41d4-a716-446655440005', '2024-10-21 09:00:00+00', 'Project Kickoff', 
 'Eerste meeting met Demi Ormel. Project scope besproken, verwachtingen afgestemd.',
 'Demi Ormel, Project Manager', 'Meeting', '550e8400-e29b-41d4-a716-446655440003', 'YOUR_USER_ID_HERE', NOW(), NOW()),
('770e8400-e29b-41d4-a716-446655440006', '2024-10-23 11:30:00+00', 'Progress Update', 
 'Tussentijdse update. Goed voortgang, enkele aanpassingen aan requirements.',
 'Demi Ormel', 'Call', '550e8400-e29b-41d4-a716-446655440003', 'YOUR_USER_ID_HERE', NOW(), NOW());

-- Insert Project Moments
INSERT INTO project_moments (id, date, title, notes, moment_type, project_id, user_id, created_at, updated_at) VALUES
-- Agile Portfolio moments
('880e8400-e29b-41d4-a716-446655440001', '2024-10-15 09:00:00+00', 'Project Start', 
 'Agile Portfolio project gestart. Doel: demonstreren van agile methodologieën en best practices.', 
 'Milestone', '550e8400-e29b-41d4-a716-446655440001', 'YOUR_USER_ID_HERE', NOW(), NOW()),
('880e8400-e29b-41d4-a716-446655440002', '2024-10-17 14:00:00+00', 'First Sprint Complete', 
 'Eerste sprint succesvol afgerond. Alle user stories geïmplementeerd en getest.', 
 'Milestone', '550e8400-e29b-41d4-a716-446655440001', 'YOUR_USER_ID_HERE', NOW(), NOW()),

-- Rijksuniversiteit Groningen moments
('880e8400-e29b-41d4-a716-446655440003', '2024-10-10 14:30:00+00', 'Research Proposal Approved', 
 'Onderzoeksvoorstel goedgekeurd door de commissie. Groen licht voor start van het onderzoek.', 
 'Milestone', '550e8400-e29b-41d4-a716-446655440002', 'YOUR_USER_ID_HERE', NOW(), NOW()),
('880e8400-e29b-41d4-a716-446655440004', '2024-10-13 10:00:00+00', 'Data Collection Phase', 
 'Start van de dataverzameling fase. Eerste resultaten zijn veelbelovend.', 
 'Milestone', '550e8400-e29b-41d4-a716-446655440002', 'YOUR_USER_ID_HERE', NOW(), NOW()),

-- Demi Ormel moments
('880e8400-e29b-41d4-a716-446655440005', '2024-10-20 11:15:00+00', 'Project Agreement Signed', 
 'Contract en projectovereenkomst ondertekend. Officiële start van de samenwerking.', 
 'Milestone', '550e8400-e29b-41d4-a716-446655440003', 'YOUR_USER_ID_HERE', NOW(), NOW()),
('880e8400-e29b-41d4-a716-446655440006', '2024-10-22 16:00:00+00', 'Requirements Finalized', 
 'Alle requirements zijn vastgesteld en goedgekeurd door de stakeholder.', 
 'Milestone', '550e8400-e29b-41d4-a716-446655440003', 'YOUR_USER_ID_HERE', NOW(), NOW());

-- Insert Contacts
INSERT INTO contacts (id, full_name, email, phone, photo_path, notes, created_date, project_id, user_id, created_at, updated_at) VALUES
-- Agile Portfolio contacts
('990e8400-e29b-41d4-a716-446655440001', 'Scrum Master', 'scrum.master@company.com', '+31 6 12345678', NULL, 
 'Ervaren Scrum Master met 5+ jaar ervaring in agile development.', '2024-10-15 09:00:00+00', '550e8400-e29b-41d4-a716-446655440001', 'YOUR_USER_ID_HERE', NOW(), NOW()),
('990e8400-e29b-41d4-a716-446655440002', 'Product Owner', 'product.owner@company.com', '+31 6 87654321', NULL, 
 'Product Owner verantwoordelijk voor de product backlog en stakeholder communicatie.', '2024-10-15 09:00:00+00', '550e8400-e29b-41d4-a716-446655440001', 'YOUR_USER_ID_HERE', NOW(), NOW()),

-- Rijksuniversiteit Groningen contacts
('990e8400-e29b-41d4-a716-446655440003', 'Prof. Dr. Supervisor', 'supervisor@rug.nl', '+31 50 363 1234', NULL, 
 'Hoofdonderzoeker en supervisor voor het academische project.', '2024-10-10 14:30:00+00', '550e8400-e29b-41d4-a716-446655440002', 'YOUR_USER_ID_HERE', NOW(), NOW()),
('990e8400-e29b-41d4-a716-446655440004', 'Research Assistant', 'research.assistant@rug.nl', '+31 6 11111111', NULL, 
 'Onderzoeksassistent die ondersteuning biedt bij dataverzameling en analyse.', '2024-10-10 14:30:00+00', '550e8400-e29b-41d4-a716-446655440002', 'YOUR_USER_ID_HERE', NOW(), NOW()),

-- Demi Ormel contacts
('990e8400-e29b-41d4-a716-446655440005', 'Demi Ormel', 'demi.ormel@email.com', '+31 6 22222222', NULL, 
 'Hoofdcontactpersoon voor dit project. Directe communicatie en besluitvorming.', '2024-10-20 11:15:00+00', '550e8400-e29b-41d4-a716-446655440003', 'YOUR_USER_ID_HERE', NOW(), NOW()),
('990e8400-e29b-41d4-a716-446655440006', 'Project Manager', 'pm@company.com', '+31 6 33333333', NULL, 
 'Project Manager verantwoordelijk voor planning en coördinatie.', '2024-10-20 11:15:00+00', '550e8400-e29b-41d4-a716-446655440003', 'YOUR_USER_ID_HERE', NOW(), NOW());

-- Insert Sample Documents (placeholder entries)
INSERT INTO documents (id, name, file_url, added_date, category, file_type, project_id, user_id, created_at, updated_at) VALUES
-- Agile Portfolio documents
('aa0e8400-e29b-41d4-a716-446655440001', 'Sprint Planning Document', '/documents/sprint_planning.pdf', '2024-10-15 10:00:00+00', 
 'Document', 'pdf', '550e8400-e29b-41d4-a716-446655440001', 'YOUR_USER_ID_HERE', NOW(), NOW()),
('aa0e8400-e29b-41d4-a716-446655440002', 'User Stories Template', '/documents/user_stories.docx', '2024-10-15 11:00:00+00', 
 'Document', 'docx', '550e8400-e29b-41d4-a716-446655440001', 'YOUR_USER_ID_HERE', NOW(), NOW()),

-- Rijksuniversiteit Groningen documents
('aa0e8400-e29b-41d4-a716-446655440003', 'Research Proposal', '/documents/research_proposal.pdf', '2024-10-10 15:00:00+00', 
 'Document', 'pdf', '550e8400-e29b-41d4-a716-446655440002', 'YOUR_USER_ID_HERE', NOW(), NOW()),
('aa0e8400-e29b-41d4-a716-446655440004', 'Literature Review', '/documents/literature_review.docx', '2024-10-12 16:00:00+00', 
 'Document', 'docx', '550e8400-e29b-41d4-a716-446655440002', 'YOUR_USER_ID_HERE', NOW(), NOW()),

-- Demi Ormel documents
('aa0e8400-e29b-41d4-a716-446655440005', 'Project Contract', '/documents/project_contract.pdf', '2024-10-20 12:00:00+00', 
 'Document', 'pdf', '550e8400-e29b-41d4-a716-446655440003', 'YOUR_USER_ID_HERE', NOW(), NOW()),
('aa0e8400-e29b-41d4-a716-446655440006', 'Requirements Document', '/documents/requirements.docx', '2024-10-21 14:00:00+00', 
 'Document', 'docx', '550e8400-e29b-41d4-a716-446655440003', 'YOUR_USER_ID_HERE', NOW(), NOW());

-- Verify the data was inserted
SELECT 'Projects inserted:' as info, COUNT(*) as count FROM projects WHERE user_id = 'YOUR_USER_ID_HERE'
UNION ALL
SELECT 'Todo items inserted:', COUNT(*) FROM todo_items WHERE user_id = 'YOUR_USER_ID_HERE'
UNION ALL
SELECT 'Contact moments inserted:', COUNT(*) FROM contact_moments WHERE user_id = 'YOUR_USER_ID_HERE'
UNION ALL
SELECT 'Project moments inserted:', COUNT(*) FROM project_moments WHERE user_id = 'YOUR_USER_ID_HERE'
UNION ALL
SELECT 'Contacts inserted:', COUNT(*) FROM contacts WHERE user_id = 'YOUR_USER_ID_HERE'
UNION ALL
SELECT 'Documents inserted:', COUNT(*) FROM documents WHERE user_id = 'YOUR_USER_ID_HERE';
