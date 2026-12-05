-- FCPL 2026 confirmed dates. Review before running in Supabase SQL Editor.
-- Preserves match teams, scores, results, start_time, venue and auction data.
BEGIN;
DO $$ BEGIN
 IF (SELECT count(*) FROM public.fcpl_matches WHERE match_id IN
 ('M01','M02','M03','M04','M05','M06','M07','M08','M09','M10','M11','M12','M13','M14','M15') AND stage='League') <> 15 THEN
  RAISE EXCEPTION 'Expected 15 existing league fixtures M01-M15. No changes applied.';
 END IF;
 IF EXISTS (SELECT 1 FROM public.fcpl_matches WHERE match_id IN ('M16','M17','M18')
  AND stage NOT IN ('Semifinal','Final')) THEN
  RAISE EXCEPTION 'Unexpected knockout match stage; no changes applied.';
 END IF;
END $$;
UPDATE public.fcpl_matches
 SET match_date=DATE '2027-01-30'
 WHERE match_id IN ('M01','M02','M03','M04','M05','M06','M07','M08','M09','M10','M11','M12','M13','M14','M15')
   AND stage='League' AND match_date IS DISTINCT FROM DATE '2027-01-30';
UPDATE public.fcpl_matches
 SET match_date=DATE '2027-01-31'
 WHERE match_id IN ('M16','M17','M18')
   AND stage IN ('Semifinal','Final') AND match_date IS DISTINCT FROM DATE '2027-01-31';
COMMIT;
SELECT match_id,stage,match_date,start_time,status FROM public.fcpl_matches
WHERE match_id IN ('M01','M02','M03','M04','M05','M06','M07','M08','M09','M10','M11','M12','M13','M14','M15','M16','M17','M18') ORDER BY match_id;
