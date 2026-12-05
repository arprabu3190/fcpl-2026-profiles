-- FCPL Match Centre. No changes to players, auction, or existing teams.
BEGIN;
CREATE TABLE IF NOT EXISTS public.fcpl_match_admins (user_id uuid PRIMARY KEY);
ALTER TABLE public.fcpl_match_admins ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS fcpl_admin_self_read ON public.fcpl_match_admins;
CREATE POLICY fcpl_admin_self_read ON public.fcpl_match_admins FOR SELECT TO authenticated USING(user_id=auth.uid());
GRANT SELECT ON public.fcpl_match_admins TO authenticated;
-- Assign authorized users manually in SQL Editor after verifying auth.users.
-- Example: INSERT INTO public.fcpl_match_admins(user_id) SELECT id FROM auth.users WHERE email='your-admin-email';
CREATE TABLE IF NOT EXISTS public.fcpl_matches (
 match_id text PRIMARY KEY, stage text NOT NULL CHECK(stage IN ('League','Semifinal','Final')),
 round_no integer, team1_id text NOT NULL REFERENCES public.teams(team_id),
 team2_id text NOT NULL REFERENCES public.teams(team_id),
 status text NOT NULL DEFAULT 'Scheduled' CHECK(status IN ('Scheduled','Draft','Completed')),
 result_type text CHECK(result_type IN ('Win','Tie','No Result')),
 winner_id text REFERENCES public.teams(team_id),
 match_date date, start_time time, venue text, player_of_match text,
 result_note text, confirmed_at timestamptz,
 CHECK(team1_id<>team2_id),
 CHECK(winner_id IS NULL OR winner_id=team1_id OR winner_id=team2_id),
 CHECK(status<>'Completed' OR (result_type IS NOT NULL AND
   ((result_type='Win' AND winner_id IS NOT NULL) OR
    (result_type IN ('Tie','No Result') AND winner_id IS NULL))))
);
CREATE TABLE IF NOT EXISTS public.fcpl_match_innings (
 match_id text NOT NULL REFERENCES public.fcpl_matches(match_id) ON DELETE CASCADE,
 team_id text NOT NULL REFERENCES public.teams(team_id),
 runs integer NOT NULL CHECK(runs>=0), wickets integer NOT NULL CHECK(wickets BETWEEN 0 AND 10),
 balls_faced integer NOT NULL CHECK(balls_faced>0),
 all_out boolean NOT NULL DEFAULT false,
 PRIMARY KEY(match_id,team_id)
);
CREATE TABLE IF NOT EXISTS public.fcpl_tournament_settings (
 id integer PRIMARY KEY DEFAULT 1 CHECK(id=1), overs_per_innings integer NOT NULL DEFAULT 8 CHECK(overs_per_innings BETWEEN 1 AND 50),
 points_win integer NOT NULL DEFAULT 2,points_tie integer NOT NULL DEFAULT 1,points_no_result integer NOT NULL DEFAULT 1
);
INSERT INTO public.fcpl_tournament_settings(id) VALUES(1) ON CONFLICT(id) DO NOTHING;
ALTER TABLE public.fcpl_matches ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.fcpl_match_innings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.fcpl_tournament_settings ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS fcpl_matches_public_read ON public.fcpl_matches;
CREATE POLICY fcpl_matches_public_read ON public.fcpl_matches FOR SELECT TO anon,authenticated USING(true);
DROP POLICY IF EXISTS fcpl_innings_public_read ON public.fcpl_match_innings;
CREATE POLICY fcpl_innings_public_read ON public.fcpl_match_innings FOR SELECT TO anon,authenticated USING(true);
DROP POLICY IF EXISTS fcpl_settings_public_read ON public.fcpl_tournament_settings;
CREATE POLICY fcpl_settings_public_read ON public.fcpl_tournament_settings FOR SELECT TO anon,authenticated USING(true);
GRANT SELECT ON public.fcpl_matches,public.fcpl_match_innings,public.fcpl_tournament_settings TO anon,authenticated;
-- Authorized Admin IDs are stored in fcpl_match_admins. Do not grant anonymous writes.
-- Results can be saved by authenticated Admin via RPC only.
CREATE OR REPLACE FUNCTION public.fcpl_save_match_result(
 p_match_id text,p_result_type text,p_winner_id text,
 p_runs1 integer,p_wickets1 integer,p_balls1 integer,p_allout1 boolean,
 p_runs2 integer,p_wickets2 integer,p_balls2 integer,p_allout2 boolean,
 p_player_of_match text DEFAULT NULL,p_note text DEFAULT NULL,p_confirm boolean DEFAULT false)
RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE m public.fcpl_matches%rowtype; v_max integer;
BEGIN
 IF auth.uid() IS NULL OR NOT EXISTS(SELECT 1 FROM public.fcpl_match_admins WHERE user_id=auth.uid()) THEN RAISE EXCEPTION 'Authorized FCPL administrator required'; END IF;
 SELECT * INTO m FROM public.fcpl_matches WHERE match_id=p_match_id FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Match % does not exist',p_match_id; END IF;
 SELECT overs_per_innings*6 INTO v_max FROM public.fcpl_tournament_settings WHERE id=1;
 IF p_result_type NOT IN ('Win','Tie','No Result') THEN RAISE EXCEPTION 'Invalid result type'; END IF;
 IF p_result_type='Win' AND (p_winner_id IS NULL OR p_winner_id NOT IN (m.team1_id,m.team2_id)) THEN RAISE EXCEPTION 'Select winning team'; END IF;
 IF p_result_type<>'Win' AND p_winner_id IS NOT NULL THEN RAISE EXCEPTION 'Tie/No Result must not have winner'; END IF;
 IF p_result_type='No Result' THEN
  DELETE FROM public.fcpl_match_innings WHERE match_id=p_match_id;
 ELSE
  IF p_runs1 IS NULL OR p_runs2 IS NULL OR p_wickets1 IS NULL OR p_wickets2 IS NULL OR p_balls1 IS NULL OR p_balls2 IS NULL
   OR p_runs1<0 OR p_runs2<0 OR p_wickets1 NOT BETWEEN 0 AND 10 OR p_wickets2 NOT BETWEEN 0 AND 10
   OR p_balls1 NOT BETWEEN 1 AND v_max OR p_balls2 NOT BETWEEN 1 AND v_max THEN RAISE EXCEPTION 'Invalid innings values'; END IF;
  IF (p_allout1 AND p_wickets1<>10) OR (p_allout2 AND p_wickets2<>10) THEN RAISE EXCEPTION 'All out requires 10 wickets'; END IF;
  IF p_result_type='Tie' AND p_runs1<>p_runs2 THEN RAISE EXCEPTION 'Tied scores must be equal'; END IF;
  IF p_result_type='Win' AND ((p_winner_id=m.team1_id AND p_runs1<=p_runs2) OR (p_winner_id=m.team2_id AND p_runs2<=p_runs1)) THEN
   RAISE EXCEPTION 'Winner must have higher runs (Super Over outcomes require a separate rule)'; END IF;
  INSERT INTO public.fcpl_match_innings(match_id,team_id,runs,wickets,balls_faced,all_out)
   VALUES(p_match_id,m.team1_id,p_runs1,p_wickets1,p_balls1,p_allout1)
   ON CONFLICT(match_id,team_id) DO UPDATE SET runs=excluded.runs,wickets=excluded.wickets,balls_faced=excluded.balls_faced,all_out=excluded.all_out;
  INSERT INTO public.fcpl_match_innings(match_id,team_id,runs,wickets,balls_faced,all_out)
   VALUES(p_match_id,m.team2_id,p_runs2,p_wickets2,p_balls2,p_allout2)
   ON CONFLICT(match_id,team_id) DO UPDATE SET runs=excluded.runs,wickets=excluded.wickets,balls_faced=excluded.balls_faced,all_out=excluded.all_out;
 END IF;
 UPDATE public.fcpl_matches SET status=CASE WHEN p_confirm THEN 'Completed' ELSE 'Draft' END,
  result_type=p_result_type,winner_id=p_winner_id,player_of_match=p_player_of_match,result_note=p_note,
  confirmed_at=CASE WHEN p_confirm THEN now() ELSE NULL END WHERE match_id=p_match_id;
 RETURN CASE WHEN p_confirm THEN 'Result confirmed' ELSE 'Draft saved' END;
END $$;
REVOKE ALL ON FUNCTION public.fcpl_save_match_result(text,text,text,integer,integer,integer,boolean,integer,integer,integer,boolean,text,text,boolean) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.fcpl_save_match_result(text,text,text,integer,integer,integer,boolean,integer,integer,integer,boolean,text,text,boolean) TO authenticated;
-- Standings: overs are stored as balls, all-out innings use full scheduled quota for NRR.
CREATE OR REPLACE VIEW public.fcpl_points_table AS
WITH league AS (
 SELECT m.*,i1.runs r1,i1.balls_faced b1,i1.all_out a1,i2.runs r2,i2.balls_faced b2,i2.all_out a2
 FROM public.fcpl_matches m
 LEFT JOIN public.fcpl_match_innings i1 ON i1.match_id=m.match_id AND i1.team_id=m.team1_id
 LEFT JOIN public.fcpl_match_innings i2 ON i2.match_id=m.match_id AND i2.team_id=m.team2_id
 WHERE m.stage='League' AND m.status='Completed'
), side AS (
 SELECT team1_id team_id,team2_id opponent_id,result_type,winner_id,r1 scored,r2 conceded,b1 balls_for,b2 balls_against,a1 allout_for,a2 allout_against FROM league
 UNION ALL
 SELECT team2_id,team1_id,result_type,winner_id,r2,r1,b2,b1,a2,a1 FROM league
), sums AS (
 SELECT t.team_id,t.team_name,COUNT(s.team_id)::integer played,
 COUNT(*) FILTER(WHERE s.result_type='Win' AND s.winner_id=t.team_id)::integer won,
 COUNT(*) FILTER(WHERE s.result_type='Win' AND s.winner_id<>t.team_id)::integer lost,
 COUNT(*) FILTER(WHERE s.result_type='Tie')::integer tied,
 COUNT(*) FILTER(WHERE s.result_type='No Result')::integer no_result,
 COALESCE(SUM(CASE WHEN s.result_type='No Result' THEN 0 ELSE s.scored END),0)::bigint runs_for,
 COALESCE(SUM(CASE WHEN s.result_type='No Result' THEN 0 ELSE s.conceded END),0)::bigint runs_against,
 COALESCE(SUM(CASE WHEN s.result_type='No Result' THEN 0 WHEN s.allout_for THEN cfg.overs_per_innings*6 ELSE s.balls_for END),0)::bigint balls_for,
 COALESCE(SUM(CASE WHEN s.result_type='No Result' THEN 0 WHEN s.allout_against THEN cfg.overs_per_innings*6 ELSE s.balls_against END),0)::bigint balls_against,
 COALESCE(SUM(CASE WHEN s.result_type='Win' AND s.winner_id=t.team_id THEN cfg.points_win WHEN s.result_type='Tie' THEN cfg.points_tie WHEN s.result_type='No Result' THEN cfg.points_no_result ELSE 0 END),0)::integer points
 FROM public.teams t CROSS JOIN public.fcpl_tournament_settings cfg
 LEFT JOIN side s ON s.team_id=t.team_id
 GROUP BY t.team_id,t.team_name
)
SELECT *, CASE WHEN balls_for>0 AND balls_against>0 THEN
 ROUND((runs_for*6.0/balls_for-runs_against*6.0/balls_against)::numeric,3) ELSE 0::numeric END AS nrr
FROM sums;
GRANT SELECT ON public.fcpl_points_table TO anon,authenticated;
COMMIT;
-- Team IDs must be mapped from your live public.teams before inserting fixtures.
SELECT team_id,team_name FROM public.teams ORDER BY team_name;
