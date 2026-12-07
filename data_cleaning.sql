
-- =====================================================================
USE WorldCup2022;
GO


 
-- 1) أفضل 10 هدافين في البطولة
 
SELECT TOP 10
    p.player,
    p.team,
    p.position,
    f.goals,
    f.assists,
    f.games
FROM fact_player f
INNER JOIN dim_player p
    ON p.player_id = f.player_id
WHERE f.goals IS NOT NULL
ORDER BY f.goals DESC, f.assists DESC;

-- 
-- 2) علاقة الاستحواذ بالأداء  xG الأعلى في المباراة)
-- 
SELECT
    CASE
        WHEN home_xg > away_xg THEN N'الفريق صاحب الأداء الأفضل (Home)'
        ELSE N'الفريق صاحب الأداء الأضعف (Home)'
    END AS performance_group,
    AVG(home_possession) AS avg_possession
FROM fact_match
GROUP BY
    CASE
        WHEN home_xg > away_xg THEN N'الفريق صاحب الأداء الأفضل (Home)'
        ELSE N'الفريق صاحب الأداء الأضعف (Home)'
    END;
GO


-- 
-- 3) أكثر 10 ملاعب استقطابًا للجمهور
-- 
SELECT TOP 10
    venue,
    COUNT(*)       AS matches_hosted,
    AVG(attendance) AS avg_attendance
FROM fact_match
GROUP BY venue
ORDER BY avg_attendance DESC;
GO


-- 
-- 4) ترتيب الفرق بالإنذارات (البطاقات الصفراء والحمراء)
-- 
SELECT
    d.team,
    ft.cards_yellow,
    ft.cards_red,
    (ft.cards_yellow + (ft.cards_red * 2)) AS discipline_penalty_score
FROM fact_team_tournament ft
INNER JOIN dim_team d
    ON d.team_id = ft.team_id
ORDER BY discipline_penalty_score DESC;
GO


-- 
-- 5) متوسط الفاولات الممنوحة لكل حكم
-- 
SELECT
    referee,
    COUNT(*)                                    AS matches_officiated,
    AVG(home_fouls + away_fouls)                AS avg_total_fouls_per_match
FROM fact_match
GROUP BY referee
HAVING COUNT(*) >= 2
ORDER BY avg_total_fouls_per_match DESC;
GO


-- 
-- 6) أداء الفرق من حيث الأهداف طبقًا لمعدل الفرص المحققة (Goals vs xG)
-- 
SELECT
    d.team,
    ft.goals,
    ft.xg,
    CASE
        WHEN ft.goals > ft.xg THEN N'أداء هجومي أعلى من المتوقع'
        WHEN ft.goals < ft.xg THEN N'أداء هجومي أقل من المتوقع'
        ELSE N'مطابق للمتوقع'
    END AS performance_flag
FROM fact_team_tournament ft
INNER JOIN dim_team d
    ON d.team_id = ft.team_id
ORDER BY ft.goals - ft.xg DESC;
GO


-- 
-- 7) أعلى 10 لاعبين دقة في التمرير (بحد أدنى 100 تمريرة عشان الرقم موثوق)
-- 
SELECT TOP 10
    p.player,
    p.team,
    f.passes AS total_passes,
    f.passes_pct
FROM fact_player f
INNER JOIN dim_player p
    ON p.player_id = f.player_id
WHERE f.passes >= 100
ORDER BY f.passes_pct DESC;
GO


-- 8) أكثر 10 فرق استحواذًا على الكرة (باستخدام UNION لدمج ظهورهم كـ Home و Away)
SELECT TOP 10
    team,
    AVG(possession) AS avg_possession
FROM (
    SELECT home_team AS team, home_possession AS possession FROM fact_match
    UNION ALL
    SELECT away_team, away_possession FROM fact_match
) AS team_matches
GROUP BY team
ORDER BY avg_possession DESC;
GO


-- 9) ا أعلى منتخب في متوسط أعمار اللاعبين
SELECT TOP 1 d.team, ft.avg_age
FROM fact_team_tournament ft
INNER JOIN dim_team d ON d.team_id = ft.team_id
ORDER BY ft.avg_age DESC;

-- 9.2) أقل منتخب في متوسط أعمار اللاعبين
SELECT TOP 1 d.team, ft.avg_age
FROM fact_team_tournament ft
INNER JOIN dim_team d ON d.team_id = ft.team_id
ORDER BY ft.avg_age ASC;

-- 9.3) أكبر لاعب سنًا (أول رقمين = السنين، آخر 3 أرقام = الأيام)
SELECT TOP 1 player, team, age
FROM dim_player
ORDER BY LEFT(age, 2) DESC, SUBSTRING(age, 4, 3) DESC;

-- 9.4) أصغر لاعب سنًا
SELECT TOP 1 player, team, age
FROM dim_player
ORDER BY LEFT(age, 2) ASC, SUBSTRING(age, 4, 3) ASC;
GO


 10) تصنيف الفرق: هجومي / دفاعي / متوازن (دور المجموعات)
SELECT
    d.team,
    fg.goals_scored,
    fg.goals_against,
    fg.goal_difference,
    CASE
        WHEN fg.goals_scored > fg.goals_against + 2 THEN N'هجومي بامتياز'
        WHEN fg.goals_against > fg.goals_scored + 2 THEN N'دفاعي ضعيف'
        ELSE N'متوازن'
    END AS team_style
FROM fact_team_group_stage fg
INNER JOIN dim_team d
    ON d.team_id = fg.team_id
ORDER BY fg.goal_difference DESC;
GO
