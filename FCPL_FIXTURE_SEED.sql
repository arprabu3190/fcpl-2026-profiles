-- Insert proposed league fixtures ONLY when the expected six teams exist.
-- Existing fixtures/results are preserved (ON CONFLICT DO NOTHING).
DO $$
DECLARE ids text[];
BEGIN
 SELECT ARRAY[
 (SELECT team_id FROM public.teams WHERE lower(team_name)='firstcity super kings' LIMIT 1),
 (SELECT team_id FROM public.teams WHERE lower(team_name)='firstcity strikers' LIMIT 1),
 (SELECT team_id FROM public.teams WHERE lower(team_name)='fc titans' LIMIT 1),
 (SELECT team_id FROM public.teams WHERE lower(team_name)='fc xi' LIMIT 1),
 (SELECT team_id FROM public.teams WHERE lower(team_name)='fc dragons' LIMIT 1),
 (SELECT team_id FROM public.teams WHERE lower(team_name)='fc gladiators' LIMIT 1)
 ] INTO ids;
 IF array_position(ids,NULL) IS NOT NULL THEN
 RAISE EXCEPTION 'Team names differ from fixture seed. Review SELECT team_id,team_name FROM public.teams first.'; END IF;
 INSERT INTO public.fcpl_matches(match_id,stage,round_no,team1_id,team2_id)
 VALUES
 ('M01','League',1,ids[1],ids[6]),('M02','League',1,ids[2],ids[5]),('M03','League',1,ids[3],ids[4]),
 ('M04','League',2,ids[1],ids[5]),('M05','League',2,ids[6],ids[4]),('M06','League',2,ids[2],ids[3]),
 ('M07','League',3,ids[1],ids[4]),('M08','League',3,ids[5],ids[3]),('M09','League',3,ids[6],ids[2]),
 ('M10','League',4,ids[1],ids[3]),('M11','League',4,ids[4],ids[2]),('M12','League',4,ids[5],ids[6]),
 ('M13','League',5,ids[1],ids[2]),('M14','League',5,ids[3],ids[6]),('M15','League',5,ids[4],ids[5])
 ON CONFLICT(match_id) DO NOTHING;
END $$;
