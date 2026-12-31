-- Laatkomers (bv. instappen op maandag 4 januari):
--  * claim_registration staat nieuwe deelnemers toe tot het einde van de challenge (aanmeldingen voegt de organisatie zelf toe);
--  * participants.starts_on = dag van instappen; person_days telt pas vanaf die dag
--    (of vanaf de vroegste dag die iemand zelf doorgeeft), zodat de teambonus niet met terugwerkende kracht verdwijnt.
-- Zie de toegepaste migratie 'late_joiners' in productie voor de volledige functies.
alter table participants add column if not exists starts_on date;
